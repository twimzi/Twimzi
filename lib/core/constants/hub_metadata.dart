import 'package:flutter/material.dart';

class HubMetadata {
  const HubMetadata({
    required this.title,
    required this.description,
    required this.icon,
  });

  final String title;
  final String description;
  final IconData icon;

  static const explore = HubMetadata(
    title: 'Explore',
    description: 'Discover businesses, products, services and offers.',
    icon: Icons.explore_outlined,
  );
  static const b2b = HubMetadata(
    title: 'B2B',
    description: 'Explore business-to-business opportunities on Twimzi.',
    icon: Icons.handshake_outlined,
  );
  static const blogNews = HubMetadata(
    title: 'Blog & News',
    description: 'Read updates and useful information from Twimzi.',
    icon: Icons.article_outlined,
  );
  static const about = HubMetadata(
    title: 'About Twimzi',
    description: 'Learn about the platform and how it supports local business.',
    icon: Icons.info_outline_rounded,
  );
  static const legal = HubMetadata(
    title: 'Legal',
    description: 'Find privacy, terms and support information.',
    icon: Icons.gavel_outlined,
  );
}
