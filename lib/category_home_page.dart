import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:applauncher/app_drawer.dart';
import 'package:applauncher/app_model.dart';

enum CategoryIconStyle { whiteOutline, blackOutline, color }

IconData _categoryOutlineIcon(String? key) {
  switch ((key ?? '').toUpperCase()) {
    case 'ART_AND_DESIGN':
    case 'PERSONALIZATION':
      return CupertinoIcons.paintbrush;
    case 'BOOKS_AND_REFERENCE':
      return CupertinoIcons.book;
    case 'BUSINESS':
      return CupertinoIcons.briefcase;
    case 'COMICS':
    case 'COMMUNICATION':
      return CupertinoIcons.chat_bubble;
    case 'EDUCATION':
    case 'GAME_EDUCATIONAL':
      return Icons.school_outlined;
    case 'ENTERTAINMENT':
      return CupertinoIcons.film;
    case 'EVENTS':
      return CupertinoIcons.calendar;
    case 'FINANCE':
      return CupertinoIcons.creditcard;
    case 'FOOD_AND_DRINK':
    case 'SHOPPING':
      return CupertinoIcons.cart;
    case 'HEALTH_AND_FITNESS':
    case 'MEDICAL':
      return CupertinoIcons.heart;
    case 'HOUSE_AND_HOME':
      return CupertinoIcons.house;
    case 'LIBRARIES_AND_DEMO':
      return CupertinoIcons.lab_flask;
    case 'LIFESTYLE':
    case 'SOCIAL':
      return CupertinoIcons.person_2;
    case 'MAPS_AND_NAVIGATION':
      return CupertinoIcons.map;
    case 'MUSIC_AND_AUDIO':
      return CupertinoIcons.music_note;
    case 'NEWS_AND_MAGAZINES':
      return CupertinoIcons.doc_text;
    case 'PHOTOGRAPHY':
      return CupertinoIcons.camera;
    case 'PRODUCTIVITY':
      return CupertinoIcons.checkmark_rectangle;
    case 'SPORTS':
      return Icons.sports_soccer_outlined;
    case 'GAME_SPORTS':
      return Icons.sports_football_outlined;
    case 'TOOLS':
      return CupertinoIcons.wrench;
    case 'TRAVEL_AND_LOCAL':
      return CupertinoIcons.airplane;
    case 'VIDEO_PLAYERS':
      return CupertinoIcons.play_rectangle;
    case 'WEATHER':
      return CupertinoIcons.cloud;
    case 'GAME_ACTION':
      return Icons.sports_martial_arts_outlined;
    case 'GAME_ADVENTURE':
      return Icons.explore_outlined;
    case 'GAME_ARCADE':
      return Icons.videogame_asset_outlined;
    case 'GAME_BOARD':
      return Icons.grid_on_outlined;
    case 'GAME_CARD':
      return Icons.style_outlined;
    case 'GAME_CASINO':
      return Icons.casino_outlined;
    case 'GAME_CASUAL':
      return Icons.bubble_chart_outlined;
    case 'GAME_PUZZLE':
      return Icons.extension_outlined;
    case 'GAME_RACING':
      return Icons.sports_motorsports_outlined;
    case 'GAME_ROLE_PLAYING':
      return Icons.shield_outlined;
    case 'GAME_SIMULATION':
      return Icons.precision_manufacturing_outlined;
    case 'GAME_STRATEGY':
      return Icons.psychology_outlined;
    case 'GAME_TRIVIA':
      return Icons.quiz_outlined;
    case 'GAME_WORD':
      return Icons.text_fields_outlined;
    case '--GAMES--':
      return Icons.sports_esports_outlined;
    case '--RECENT--':
      return Icons.history;
    case '--FREQUENT--':
      return Icons.local_fire_department_outlined;
    default:
      return CupertinoIcons.square_grid_2x2;
  }
}

/// Category-first landing page with Apps/Games filters and selectable icons.
class CategoryHomePage extends StatelessWidget {
  final List<CategoryItem>? categories;
  final List<AppItem>? apps;
  final bool showGames;
  final CategoryIconStyle iconStyle;
  final ValueChanged<bool> onFilterChanged;
  final ValueChanged<CategoryItem> onCategorySelected;

  const CategoryHomePage({
    Key? key,
    required this.categories,
    required this.apps,
    required this.showGames,
    this.iconStyle = CategoryIconStyle.color,
    required this.onFilterChanged,
    required this.onCategorySelected,
  }) : super(key: key);

  List<Color> _categoryPalette(String? key) {
    const palettes = <String, List<Color>>{
      'ART_AND_DESIGN': [Color(0xFFFF8A45), Color(0xFFE84D8A)],
      'BOOKS_AND_REFERENCE': [Color(0xFF4589E8), Color(0xFF6249C8)],
      'BUSINESS': [Color(0xFF2389A8), Color(0xFF3955A8)],
      'COMICS': [Color(0xFFEB5B83), Color(0xFF8849C4)],
      'COMMUNICATION': [Color(0xFF23A9A0), Color(0xFF3579C9)],
      'EDUCATION': [Color(0xFF397BDD), Color(0xFF24B7C2)],
      'ENTERTAINMENT': [Color(0xFF914DE0), Color(0xFFE14B9A)],
      'EVENTS': [Color(0xFFEF7A4B), Color(0xFFD84663)],
      'FINANCE': [Color(0xFF25A879), Color(0xFF78B83E)],
      'FOOD_AND_DRINK': [Color(0xFFF09A35), Color(0xFFE45449)],
      'HEALTH_AND_FITNESS': [Color(0xFF31B985), Color(0xFF28A5B8)],
      'HOUSE_AND_HOME': [Color(0xFF6B64D9), Color(0xFF398FC4)],
      'LIBRARIES_AND_DEMO': [Color(0xFF248FA5), Color(0xFF5668C8)],
      'LIFESTYLE': [Color(0xFFE78642), Color(0xFFCD4D88)],
      'MAPS_AND_NAVIGATION': [Color(0xFF258EC2), Color(0xFF36B99A)],
      'MEDICAL': [Color(0xFFE34F64), Color(0xFF398BC3)],
      'MUSIC_AND_AUDIO': [Color(0xFF7655D9), Color(0xFFCB4AB2)],
      'NEWS_AND_MAGAZINES': [Color(0xFF427CCB), Color(0xFF37A7BC)],
      'PERSONALIZATION': [Color(0xFFB34FCE), Color(0xFF5455C7)],
      'PHOTOGRAPHY': [Color(0xFFDB5578), Color(0xFFF09245)],
      'PRODUCTIVITY': [Color(0xFF5268D8), Color(0xFF398CD0)],
      'SHOPPING': [Color(0xFFE24F81), Color(0xFFE5784A)],
      'SOCIAL': [Color(0xFF398BDB), Color(0xFFB94FCC)],
      'SPORTS': [Color(0xFF46A94D), Color(0xFF9DBD35)],
      'TOOLS': [Color(0xFF4381C8), Color(0xFF44B6C3)],
      'TRAVEL_AND_LOCAL': [Color(0xFF27A99A), Color(0xFF3A77C9)],
      'VIDEO_PLAYERS': [Color(0xFFE34F59), Color(0xFFB942A6)],
      'WEATHER': [Color(0xFF38A9D3), Color(0xFF596FD1)],
      'GAME_ACTION': [Color(0xFFE94D56), Color(0xFF9C394F)],
      'GAME_ADVENTURE': [Color(0xFF36A786), Color(0xFF3676BA)],
      'GAME_ARCADE': [Color(0xFF8C4FE0), Color(0xFFDB4A9E)],
      'GAME_BOARD': [Color(0xFF367BCB), Color(0xFF36B3C1)],
      'GAME_CARD': [Color(0xFF278D67), Color(0xFF56B982)],
      'GAME_CASINO': [Color(0xFF9B4DBE), Color(0xFFE0A13C)],
      'GAME_CASUAL': [Color(0xFFEC8F38), Color(0xFFE05C60)],
      'GAME_PUZZLE': [Color(0xFF24A9B2), Color(0xFF4E68D1)],
      'GAME_RACING': [Color(0xFFE3483D), Color(0xFF733C9F)],
      'GAME_ROLE_PLAYING': [Color(0xFF7850C9), Color(0xFFB5488E)],
      'GAME_SIMULATION': [Color(0xFF368BC1), Color(0xFF37B5A0)],
      'GAME_SPORTS': [Color(0xFF46A843), Color(0xFF238D76)],
      'GAME_STRATEGY': [Color(0xFF4658C8), Color(0xFF3989B9)],
      'GAME_TRIVIA': [Color(0xFFE4A12F), Color(0xFFE46B3D)],
      'GAME_WORD': [Color(0xFF28A5C2), Color(0xFF5367C8)],
      '--GAMES--': [Color(0xFF4C63D2), Color(0xFF9A50CE)],
      '--MISC--': [Color(0xFF667889), Color(0xFF475967)],
      '--RECENT--': [Color(0xFF3C9FC0), Color(0xFF5864C8)],
      '--FREQUENT--': [Color(0xFFE08B37), Color(0xFFD04D70)],
    };
    return palettes[(key ?? '').toUpperCase()] ??
        const [Color(0xFF596FCB), Color(0xFF9A50C2)];
  }

  Widget _colorCategoryIcon(CategoryItem category) {
    final colors = _categoryPalette(category.key);
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(13),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        boxShadow: [
          BoxShadow(
            color: colors.first.withOpacity(0.35),
            blurRadius: 7,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Center(
        child: Icon(
          _categoryOutlineIcon(category.key),
          size: 30,
          color: Colors.white,
          shadows: const [
            Shadow(
              color: Color(0x33000000),
              blurRadius: 3,
              offset: Offset(0, 1),
            ),
          ],
        ),
      ),
    );
  }

  Widget _outlineCategoryIcon(String? key) {
    final isWhite = iconStyle == CategoryIconStyle.whiteOutline;
    return Container(
      width: 48,
      height: 48,
      decoration: BoxDecoration(
        color: isWhite ? const Color(0xFF37474F) : const Color(0xFFF1F3F4),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Center(
        child: Icon(
          _categoryOutlineIcon(key),
          size: 34,
          color: isWhite ? Colors.white : Colors.black87,
        ),
      ),
    );
  }

  Widget _categoryIcon(CategoryItem category) {
    switch (iconStyle) {
      case CategoryIconStyle.color:
        return _colorCategoryIcon(category);
      case CategoryIconStyle.whiteOutline:
      case CategoryIconStyle.blackOutline:
        return _outlineCategoryIcon(category.key);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (categories == null) {
      return const Center(child: CircularProgressIndicator());
    }

    final theme = Theme.of(context);
    final textColor = theme.colorScheme.onSurface;
    final available = AppDrawer(categories: categories, apps: apps)
        .filteredCategories()
        .where((category) =>
            (category.key ?? '').toUpperCase().contains('GAME') == showGames)
        .toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          child: Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Apps'),
                selected: !showGames,
                onSelected: (selected) {
                  if (selected) onFilterChanged(false);
                },
              ),
              ChoiceChip(
                label: const Text('Games'),
                selected: showGames,
                onSelected: (selected) {
                  if (selected) onFilterChanged(true);
                },
              ),
            ],
          ),
        ),
        Expanded(
          child: available.isEmpty
              ? Center(
                  child: Text(
                    showGames
                        ? 'No game categories found'
                        : 'No app categories found',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: textColor,
                    ),
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.all(8),
                  physics: const AlwaysScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 190,
                    mainAxisExtent: 144,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                  ),
                  itemCount: available.length,
                  itemBuilder: (context, index) {
                    final category = available[index];
                    return Card(
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        autofocus: index == 0,
                        onTap: () => onCategorySelected(category),
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                width: 48,
                                height: 48,
                                child: _categoryIcon(category),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                category.name ?? 'Category',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: textColor,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${category.appCount ?? 0} apps',
                                maxLines: 1,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: textColor.withOpacity(0.75),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
