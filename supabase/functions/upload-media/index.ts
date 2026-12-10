import { AwsClient } from "npm:aws4fetch@1.0.20";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { createMediaRecord, supabase } from "../_shared/media.ts";
import { endpoint, generateObjectPath, getR2Config } from "../_shared/r2.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const MAX_FILE_SIZE = 10 * 1024 * 1024;
const MIME_EXTENSIONS: Record<string, string> = {
  "image/jpeg": "jpg",
  "image/png": "png",
  "image/webp": "webp",
  "image/gif": "gif",
};

function json(data: unknown, status = 200): Response {
  return new Response(JSON.stringify(data), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

function objectUrl(base: string, objectPath: string): string {
  const encodedPath = objectPath.split("/").map(encodeURIComponent).join("/");
  return `${base.replace(/\/$/, "")}/${encodedPath}`;
}

function decodeBase64(value: string): Uint8Array {
  const binary = atob(value);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i);
  return bytes;
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") return json({ error: "Method not allowed." }, 405);

  try {
    const authorization = req.headers.get("Authorization") ?? "";
    const token = authorization.replace(/^Bearer\s+/i, "").trim();
    if (!token || token === authorization) {
      return json({ error: "Authentication is required." }, 401);
    }

    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
    if (!supabaseUrl || !anonKey) throw new Error("Supabase authentication is not configured.");

    const authClient = createClient(supabaseUrl, anonKey, {
      auth: { persistSession: false, autoRefreshToken: false },
    });
    const { data: authData, error: authError } = await authClient.auth.getUser(token);
    if (authError || !authData.user) return json({ error: "Your session is invalid or expired." }, 401);
    const userId = authData.user.id;

    const body = await req.json();
    const action = body.action ?? "upload";
    const config = getR2Config();
    const publicBase = Deno.env.get("R2_PUBLIC_URL");
    if (!publicBase) throw new Error("Missing R2_PUBLIC_URL.");

    const aws = new AwsClient({
      accessKeyId: config.accessKeyId,
      secretAccessKey: config.secretAccessKey,
      service: "s3",
      region: "auto",
    });

    if (action === "upload") {
      const folder = typeof body.folder === "string" ? body.folder.trim() : "";
      if (!/^[a-z0-9][a-z0-9/_-]{0,63}$/i.test(folder) || folder.split("/").some((part: string) => part === "." || part === "..")) {
        return json({ error: "Invalid upload folder." }, 400);
      }

      const mimeType = typeof body.mimeType === "string" ? body.mimeType.toLowerCase() : "";
      const extension = MIME_EXTENSIONS[mimeType];
      if (!extension) return json({ error: "Only JPEG, PNG, WebP and GIF images are supported." }, 415);

      if (typeof body.fileBase64 !== "string" || body.fileBase64.length === 0) {
        return json({ error: "The image data is missing." }, 400);
      }
      if (body.fileBase64.length > Math.ceil(MAX_FILE_SIZE * 4 / 3) + 8) {
        return json({ error: "Image exceeds the 10 MB limit." }, 413);
      }

      const bytes = decodeBase64(body.fileBase64);
      if (bytes.byteLength === 0 || bytes.byteLength > MAX_FILE_SIZE) {
        return json({ error: "Image must be between 1 byte and 10 MB." }, 413);
      }

      const objectPath = generateObjectPath(folder, extension);
      const uploadUrl = objectUrl(endpoint(config), objectPath);
      const uploadResponse = await aws.fetch(uploadUrl, {
        method: "PUT",
        headers: { "Content-Type": mimeType, "Content-Length": String(bytes.byteLength) },
        body: bytes.buffer as ArrayBuffer,
      });
      if (!uploadResponse.ok) {
        throw new Error(`Cloudflare R2 upload failed (${uploadResponse.status}).`);
      }

      const publicUrl = objectUrl(publicBase, objectPath);
      try {
        const mediaId = await createMediaRecord({
          uploaded_by: userId,
          bucket_name: config.bucket,
          object_path: objectPath,
          file_name: objectPath.split("/").pop()!,
          original_name: typeof body.fileName === "string" ? body.fileName.slice(0, 255) : `upload.${extension}`,
          mime_type: mimeType,
          extension,
          file_size: bytes.byteLength,
          alt_text: typeof body.altText === "string" ? body.altText.slice(0, 500) : undefined,
          is_public: true,
        });
        return json({ success: true, mediaId, objectPath, publicUrl });
      } catch (error) {
        await aws.fetch(uploadUrl, { method: "DELETE" }).catch(() => undefined);
        throw error;
      }
    }

    if (action === "getUrls") {
      const mediaIds = Array.isArray(body.mediaIds)
        ? [...new Set(body.mediaIds.filter((id: unknown) => typeof id === "string"))].slice(0, 100)
        : [];
      if (mediaIds.length === 0) return json({ success: true, urls: {} });
      const { data: mediaRows, error: mediaRowsError } = await supabase
        .from("media")
        .select("id, object_path")
        .in("id", mediaIds)
        .eq("is_public", true);
      if (mediaRowsError) throw mediaRowsError;
      const urls = Object.fromEntries(
        (mediaRows ?? []).map((media) => [
          media.id,
          objectUrl(publicBase, media.object_path),
        ]),
      );
      return json({ success: true, urls });
    }

    if (action === "getUrl" || action === "delete") {
      const mediaId = typeof body.mediaId === "string" ? body.mediaId : "";
      if (!mediaId) return json({ error: "A media ID is required." }, 400);

      let mediaQuery = supabase
        .from("media")
        .select("id, uploaded_by, object_path, is_public")
        .eq("id", mediaId);
      if (action === "delete") {
        mediaQuery = mediaQuery.eq("uploaded_by", userId);
      } else {
        // Public media can be viewed by any authenticated user; private
        // media remains inaccessible through this endpoint.
        mediaQuery = mediaQuery.eq("is_public", true);
      }
      const { data: media, error: mediaError } = await mediaQuery.maybeSingle();
      if (mediaError) throw mediaError;
      if (!media) return json({ error: "Media not found or access denied." }, 404);

      if (action === "getUrl") {
        if (!media.is_public) return json({ error: "Private media URLs are not available through this endpoint." }, 403);
        return json({ success: true, publicUrl: objectUrl(publicBase, media.object_path) });
      }

      const deleteUrl = objectUrl(endpoint(config), media.object_path);
      const deleteResponse = await aws.fetch(deleteUrl, { method: "DELETE" });
      if (!deleteResponse.ok && deleteResponse.status !== 404) {
        throw new Error(`Cloudflare R2 delete failed (${deleteResponse.status}).`);
      }
      const { error: deleteRecordError } = await supabase
        .from("media")
        .delete()
        .eq("id", mediaId)
        .eq("uploaded_by", userId);
      if (deleteRecordError) throw deleteRecordError;
      return json({ success: true, mediaId });
    }

    return json({ error: "Unsupported media action." }, 400);
  } catch (error) {
    console.error("upload-media:", error);
    return json({ error: error instanceof Error ? error.message : "Media operation failed." }, 500);
  }
});
