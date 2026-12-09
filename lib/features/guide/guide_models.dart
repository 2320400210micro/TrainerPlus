import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

class GuideItem {
  const GuideItem({required this.title, required this.body});

  final String title;
  final String body;

  factory GuideItem.fromJson(Map<String, dynamic> json) => GuideItem(
        title: json['title'] as String,
        body: json['body'] as String,
      );
}

class GuideGroup {
  const GuideGroup({required this.name, required this.items});

  final String name;
  final List<GuideItem> items;

  factory GuideGroup.fromJson(Map<String, dynamic> json) => GuideGroup(
        name: json['name'] as String,
        items: _items(json['items']),
      );
}

class GuideSection {
  const GuideSection({
    required this.id,
    required this.title,
    required this.icon,
    required this.summary,
    required this.items,
    required this.groups,
    this.mediaNote,
  });

  final String id;
  final String title;
  final String icon;
  final String summary;
  final List<GuideItem> items;
  final List<GuideGroup> groups;
  final String? mediaNote;

  factory GuideSection.fromJson(Map<String, dynamic> json) => GuideSection(
        id: json['id'] as String,
        title: json['title'] as String,
        icon: json['icon'] as String? ?? 'menu_book',
        summary: json['summary'] as String? ?? '',
        items: _items(json['items']),
        groups: ((json['groups'] as List?) ?? const [])
            .map((g) => GuideGroup.fromJson(g as Map<String, dynamic>))
            .toList(),
        mediaNote: json['mediaNote'] as String?,
      );
}

List<GuideItem> _items(dynamic raw) => ((raw as List?) ?? const [])
    .map((e) => GuideItem.fromJson(e as Map<String, dynamic>))
    .toList();

class GuideRepository {
  const GuideRepository();

  Future<List<GuideSection>> load() async {
    final raw = await rootBundle.loadString('assets/content/guide.json');
    final data = jsonDecode(raw) as Map<String, dynamic>;
    return (data['sections'] as List)
        .map((s) => GuideSection.fromJson(s as Map<String, dynamic>))
        .toList();
  }
}
