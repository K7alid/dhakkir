import 'package:flutter/material.dart';

import '../../core/app_controller.dart';
import '../../core/arabic.dart';
import '../../core/models/adhkar.dart';
import '../reader/reader_screen.dart';
import '../theme.dart';
import 'controls.dart';

String arDhikrCount(int n) =>
    arCount(n, one: 'ذكر واحد', two: 'ذكران', few: 'أذكار', many: 'ذكرًا');

/// One category in a list: how many adhkar it holds, its name, its star.
class CategoryTile extends StatelessWidget {
  const CategoryTile(
    this.category, {
    super.key,
    this.snippet,
    this.star = true,
    this.active = false,
  });

  final AdhkarCategory category;

  /// A taste of the dhikr text under the title.
  final String? snippet;
  final bool star;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final t = Tokens.of(context);
    final c = AppScope.of(context);
    final fav = c.favorites.contains(category.id);
    return Semantics(
      button: true,
      label: '${category.title}، ${arDhikrCount(category.items.length)}',
      child: InkWell(
        borderRadius: BorderRadius.circular(Insets.radius),
        onTap: () => openReader(context, category),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsetsDirectional.only(
              start: 6,
              top: 8,
              bottom: 8,
            ),
            child: Row(
              children: [
                ArchBadge(category.items.length, active: active),
                const SizedBox(width: 14),
                Expanded(
                  child: ExcludeSemantics(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          category.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: uiText(15.5, weight: 500, color: t.ink),
                        ),
                        if (snippet != null)
                          Text(
                            snippet!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: dhikrText(16, color: t.inkSoft, height: 2.1),
                          ),
                      ],
                    ),
                  ),
                ),
                if (star)
                  IconButton(
                    tooltip: fav ? 'إزالة من المفضلة' : 'إضافة إلى المفضلة',
                    onPressed: () => c.toggleFavorite(category.id),
                    icon: Icon(
                      fav
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                      size: 22,
                      color: fav ? t.primary : t.inkSoft,
                    ),
                  )
                else
                  const SizedBox(width: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
