import 'package:collection/collection.dart' show IterableExtension;
import 'package:flutter/material.dart';
import 'dart:async';
import 'package:applauncher/app_model.dart';
import 'package:applauncher/app_drawer.dart';
import 'package:applauncher/category_select_page.dart';
import 'package:applauncher/category_home_page.dart';
import 'package:applauncher/app_grid.dart';

class AppDrawerPage extends StatefulWidget {
  AppDrawerPage({Key? key, this.title}) : super(key: key);

  final String? title;

  @override
  AppDrawerState createState() => AppDrawerState();
}

class AppDrawerState extends State<AppDrawerPage> with WidgetsBindingObserver {
  final DBProvider _db = DBProvider();
  final GlobalKey<RefreshIndicatorState> _refreshIndicatorKey =
      new GlobalKey<RefreshIndicatorState>();
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey();
  late final FocusNode _focusNode;

  late ScrollController appGridController;
  List<int> appLoc = [-1, 0];
  List<AppItem>? _apps;
  List<CategoryItem>? _categories;
  CategoryItem? _selectedCategory;
  bool _showAllApps = false;
  bool _showGames = false;
  CategoryIconStyle _categoryIconStyle = CategoryIconStyle.color;
  late bool _isDrawerRight;
  late bool _isSearching;
  String? _searchKey;
  Completer<Null>? _isLoading;
  Completer<Null>? _isCategorizing;
  AppSort? _appSort;
  AppItem? selectedApp;
  bool isSelecting = false;
  int? shortcutSupport = -1;

  bool get _isCategoryHome =>
      !_showAllApps && _selectedCategory == null && _appSort != AppSort.hidden;

  KeyEventResult _handleFocusKey(FocusNode node, RawKeyEvent event) {
    // Let normal focus traversal move between category tiles and filter chips.
    if (_isCategoryHome) return KeyEventResult.ignored;

    var key = event.logicalKey.keyLabel;
    var keyId = event.logicalKey.keyId;
    var keyCode = Preference.getInt(settingsLaunchKey);
    if (['Arrow Up', 'Arrow Down', 'Arrow Left', 'Arrow Right', 'Enter']
            .contains(key) ||
        keyCode != null && keyCode == keyId) {
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  bool get _isAllAppsHome =>
      _showAllApps && _selectedCategory == null && _appSort != AppSort.hidden;

  CategoryItem? getAppCategory(AppItem? app) {
    return _categories!.firstWhereOrNull((cat) => cat.id == app!.categoryId);
  }

  Future<void> showCategoryPickerForApp(
      AppItem app, BuildContext context) async {
    final allCategories = await _db.getCategories(all: true);
    final choices = allCategories
        .where((category) =>
            (category.type == CategoryItem.TYPE_NONE ||
                category.type == CategoryItem.TYPE_CUSTOM) &&
            category.hidden != true &&
            !(category.key?.startsWith('--') ?? false))
        .toList();
    if (!mounted || choices.isEmpty) return;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (pickerContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(pickerContext).size.height * 0.72,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
                child: Text(
                  'Set category for ${app.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(pickerContext).textTheme.titleMedium,
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView.builder(
                  itemCount: choices.length,
                  itemBuilder: (context, index) {
                    final category = choices[index];
                    final selected = app.categoryId == category.id;
                    return ListTile(
                      leading: SizedBox(
                        width: 28,
                        height: 28,
                        child: category.getImage(28),
                      ),
                      title: Text(category.name ?? ''),
                      subtitle: Text(category.key?.contains('GAME') == true
                          ? 'Games'
                          : 'Apps'),
                      trailing: selected ? const Icon(Icons.check) : null,
                      onTap: () async {
                        Navigator.of(pickerContext).pop();
                        await _db.updateAppsCategory([app], category);
                        await loadCategories(force: true);
                        await loadSelectedApps();
                        if (mounted) {
                          ScaffoldMessenger.of(this.context).showSnackBar(
                            SnackBar(
                              content:
                                  Text('Moved ${app.name} to ${category.name}'),
                            ),
                          );
                        }
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  loadSelectedApps() async {
    var apps = await _db.getApps(_selectedCategory, sort: _appSort);
    setState(() {
      _apps = apps;
    });
  }

  loadCategories({force = false}) async {
    var categories =
        await _db.getCategories(hidden: _appSort == AppSort.hidden);
    if (force ||
        _categories == null ||
        _categories!.length != categories.length) {
      setState(() {
        _categories = categories;
      });
    }
  }

  Future<void> setCategory(CategoryItem? category) async {
    setState(() {
      _selectedCategory = category;
      if (category != null) _showAllApps = false;
      appLoc[0] = -1;
      appLoc[1] = 0;
    });

    debugPrint(
        'setCategory: ' + (category != null ? category.id.toString() : 'null'));
    await loadSelectedApps();
  }

  void _setCategoryFilter(bool games) {
    setState(() => _showGames = games);
    Preference.setBool(settingsGamesView, games);
  }

  Future<void> _showAllAppsPage() async {
    if (_appSort == AppSort.hidden) {
      final savedSort = Preference.getString(settingsAppSort);
      _appSort = AppSort.values
              .firstWhereOrNull((sort) => sort.toString() == savedSort) ??
          AppSort.name;
    }
    setState(() {
      _showAllApps = true;
      _selectedCategory = null;
      appLoc[0] = -1;
      appLoc[1] = 0;
    });
    await loadSelectedApps();
    _focusNode.requestFocus();
  }

  Future<void> _showCategoriesPage() async {
    if (_appSort == AppSort.hidden) {
      final savedSort = Preference.getString(settingsAppSort);
      _appSort = AppSort.values
              .firstWhereOrNull((sort) => sort.toString() == savedSort) ??
          AppSort.name;
    }
    setState(() {
      _showAllApps = false;
      _selectedCategory = null;
      appLoc[0] = -1;
      appLoc[1] = 0;
    });
    await loadCategories(force: true);
    await loadSelectedApps();
    _focusNode.requestFocus();
  }

  List<AppItem>? filteredApps() {
    if (_isSearching && _searchKey != null && _searchKey!.length > 0) {
      return _apps!
          .where((app) =>
              app.name!.toLowerCase().contains(_searchKey!.toLowerCase()))
          .toList();
    }
    return _apps;
  }

  Future<Null> _loadApps() async {
    if (_isCategorizing != null) {
      return _isCategorizing!.future;
    }
    if (_categories != null) {
      await _checkCategoryParam();
    }
    if (_isLoading != null && !_isLoading!.isCompleted) {
      return _isLoading!.future;
    }
    _isLoading = new Completer<Null>();
    if (_categories == null) {
      await _checkCategoryParam();
    }
    var apps = await _db.getApps(_selectedCategory, sort: _appSort);
    var isNew = apps.length == 0;

    if (!isNew && _apps!.length != apps.length) {
      setState(() {
        _apps = apps;
      });
      await loadCategories();
    }
    var changed = await _db.loadApps();
    if (isNew || changed) {
      await loadSelectedApps();
      await loadCategories();
      _isLoading!.complete();
    } else {
      _isLoading!.complete();
    }

    return _isLoading!.future;
  }

  _initShortcutSupport() async {
    int? ss = await Util.platform.invokeMethod('getShortcutSupport');
    setState(() {
      shortcutSupport = ss;
    });
  }

  clearDB() async {
    await _db.clearDB();
    _selectedCategory = null;
    _categories = null;
    _apps = new List<AppItem>.empty(growable: true);
    _refreshIndicatorKey.currentState!.show();
  }

  @override
  void initState() {
    WidgetsBinding.instance.addObserver(this);
    super.initState();

    _focusNode = FocusNode(onKey: _handleFocusKey);
    appGridController = new ScrollController(
      initialScrollOffset: 0.0,
      keepScrollOffset: true,
    );
    isSelecting = false;
    _isDrawerRight = false;
    _apps = new List<AppItem>.empty(growable: true);
    _selectedCategory = null;
    _showAllApps = !Preference.getBool(settingsOpenCategoriesOnLaunch);
    _isSearching = false;
    _isCategorizing = null;
    _showGames = Preference.getBool(settingsGamesView);
    final savedIconStyle = Preference.getString(settingsCategoryIconStyle);
    _categoryIconStyle = CategoryIconStyle.values.firstWhere(
      (style) => style.toString() == savedIconStyle,
      orElse: () => CategoryIconStyle.color,
    );

    var appSort = Preference.getString(settingsAppSort);
    if (appSort != null) {
      _appSort =
          AppSort.values.firstWhereOrNull((e) => e.toString() == appSort);
    }

    WidgetsBinding.instance.addPostFrameCallback((Duration duration) async {
      var totalApps = await _db.getAppsCount();
      if (totalApps == 0) {
        await _refreshIndicatorKey.currentState!.show();
      } else {
        await _loadApps();
      }
    });
    updatePrefs();
    _initShortcutSupport();
  }

  updatePrefs() {
    setState(() {
      _isDrawerRight = Preference.getBool(settingsDrawerRight);
    });
  }

  _checkCategoryParam() async {
    int? categoryId = await Util.platform.invokeMethod(
        'getParam', <String, dynamic>{'key': 'category_id', 'type': 'int'});
    debugPrint('_checkCategoryParam: ' + categoryId.toString());
    if (categoryId == 0 || categoryId == null && _selectedCategory != null) {
      return; // didn't do anything
    }
    // Reset stuff when it's coming from category shortcut
    Navigator.popUntil(context, ModalRoute.withName('/'));
    if (_isSearching) {
      setState(() {
        _isSearching = false;
      });
      _focusNode.requestFocus();
    }
    if (isSelecting) {
      _toggleSelecting();
    }

    if (categoryId != null && categoryId > 0 && !Util.isFreeVersion) {
      if (_categories == null) {
        await loadCategories();
      }
      if (_selectedCategory == null || _selectedCategory!.id != categoryId) {
        var category =
            _categories!.where((cat) => cat.id == categoryId).toList();
        await setCategory(category.length > 0 ? category[0] : null);
      }
    } else if (_selectedCategory != null) {
      await setCategory(null);
    }
  }

  void toggleSelectedApp(AppItem? appItem) {
    setState(() {
      appItem!.selected = !appItem.selected;
    });
  }

  List<AppItem> _selectedApps() {
    return _apps!.where((app) => app.selected).toList();
  }

  void _setCategoryIconStyle(CategoryIconStyle style) {
    setState(() => _categoryIconStyle = style);
    Preference.setString(settingsCategoryIconStyle, style.toString());
  }

  void onCategorySelected(CategoryItem category) async {
    var selectedApps = _selectedApps();
    await _db.updateAppsCategory(selectedApps, category);
    await loadCategories(force: true);
    await loadSelectedApps();
    _toggleSelecting();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _focusNode.dispose();
    _db.close();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadApps();
    }
    debugPrint('State: ' + state.toString());
  }

  // @override
  // void didUpdateWidget(Widget oldWidget) {
  //   super.didUpdateWidget(oldWidget);
  // }

  void _toggleSelecting() {
    if (isSelecting) {
      _apps!.forEach((app) => app.selected = false);
    }
    setState(() {
      isSelecting = !isSelecting;
    });
  }

  String? appBarTitle() {
    if (_appSort == AppSort.hidden) {
      return 'Hidden apps' +
          (_selectedCategory != null ? ' for ' + _selectedCategory!.name! : '');
    }
    if (_selectedCategory != null) return _selectedCategory!.name;
    return _showAllApps ? 'All Apps' : 'Categories';
  }

  void _handleKeyEvent(RawKeyEvent event) {
    if (_isCategoryHome) return;
    if (_scaffoldKey.currentState != null &&
        event.runtimeType.toString() == "RawKeyDownEvent") {
      var orient = MediaQuery.of(context).orientation;
      var maxX = orient == Orientation.portrait ? 4 : 9;
      var maxY = (filteredApps()!.length / (maxX + 1)).ceil() - 1;
      var state = _scaffoldKey.currentState!;
      var key = event.logicalKey.keyLabel;
      if (key == "Arrow Left") {
        if (appLoc[0] <= 0) {
          appLoc[0] = 0;
          state.openDrawer();
        } else {
          appLoc[0]--;
        }
      } else if (key == "Arrow Right") {
        if (appLoc[0] >= maxX) {
          appLoc[0] = maxX;
          state.openEndDrawer();
        } else {
          appLoc[0]++;
        }
      } else if (key == "Arrow Down") {
        if (appLoc[0] == -1) appLoc[0] = 0;
        if (appLoc[1] < maxY) appLoc[1]++;
      } else if (key == "Arrow Up") {
        if (appLoc[1] > 0) appLoc[1]--;
      } else if (selectedApp != null) {
        var keyCode = Preference.getInt(settingsLaunchKey);
        if (key == "Enter" ||
            keyCode != null && keyCode == event.logicalKey.keyId) {
          selectedApp!.openApp();
          selectedApp = null;
          appLoc[0] = -1;
          appLoc[1] = 0;
        }
      }
      double itemHeight =
          maxY > 0 ? appGridController.position.maxScrollExtent / maxY : 0;
      appGridController.animateTo(appLoc[1] * itemHeight,
          duration: Duration(milliseconds: 100), curve: Curves.linear);
      setState(() {
        appLoc = appLoc;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    var drawer = AppDrawer(
      categories: _categories,
      apps: _apps,
      onAllAppsSelected: _showAllAppsPage,
      onCategoriesSelected: _showCategoriesPage,
    );
    AppDrawer? leftDrawer = !_isDrawerRight ? drawer : null;
    AppDrawer? rightDrawer = _isDrawerRight ? drawer : null;
    return new WillPopScope(
      onWillPop: () async {
        var allow = true;
        if (_isSearching) {
          setState(() {
            _isSearching = false;
          });
          _focusNode.requestFocus();
          allow = false;
        } else if (isSelecting) {
          _toggleSelecting();
          allow = false;
        } else if (_appSort == AppSort.hidden) {
          _appSort = AppSort.name;
          await loadCategories(force: true);
          await loadSelectedApps();
          allow = false;
        } else if (_selectedCategory != null || _showAllApps) {
          await _showCategoriesPage();
          allow = false;
        }
        return new Future(() => allow);
      },
      child: Scaffold(
          key: _scaffoldKey,
          appBar: AppBar(
            leading: _isCategoryHome || _isAllAppsHome
                ? null
                : IconButton(
                    tooltip: 'Back to categories',
                    icon: Icon(Icons.arrow_back),
                    onPressed: _showCategoriesPage,
                  ),
            title: Text(appBarTitle()!),
            actions: <Widget>[
              if (_isCategoryHome)
                IconButton(
                  tooltip: 'All Apps',
                  icon: Icon(Icons.apps),
                  onPressed: _showAllAppsPage,
                ),
              if (!_isCategoryHome)
                IconButton(
                  tooltip: "Select apps",
                  icon: Icon(isSelecting ? Icons.clear : Icons.select_all),
                  onPressed: () {
                    _toggleSelecting();
                  },
                ),
              if (!_isCategoryHome)
                new PopupMenuButton(
                    icon: Icon(Icons.sort),
                    tooltip: 'Sort apps',
                    itemBuilder: (_) => <PopupMenuItem<String>>[
                          new PopupMenuItem<String>(
                              child: const Text('Name'),
                              value: AppSort.name.toString()),
                          new PopupMenuItem<String>(
                              child: const Text('Recently Installed'),
                              value: AppSort.recentlyInstalled.toString()),
                          new PopupMenuItem<String>(
                              child: const Text('Recently Used'),
                              value: AppSort.recentlyUsed.toString()),
                          new PopupMenuItem<String>(
                              child: const Text('Frequently Used'),
                              value: AppSort.frequentlyUsed.toString()),
                          new PopupMenuItem<String>(
                              child: const Text('Least Used'),
                              value: AppSort.leastUsed.toString()),
                          new PopupMenuItem<String>(
                              child: const Text('Hidden Apps'),
                              value: AppSort.hidden.toString()),
                        ],
                    onSelected: (dynamic val) async {
                      _appSort =
                          AppSort.values.firstWhere((e) => e.toString() == val);
                      if (_appSort != AppSort.hidden) {
                        Preference.setString(settingsAppSort, val);
                      }
                      await loadCategories(force: true);
                      await loadSelectedApps();
                    }),
              if (!_isCategoryHome)
                isSelecting
                    ? new PopupMenuButton(
                        itemBuilder: (_) => <PopupMenuItem<String>>[
                              new PopupMenuItem<String>(
                                  child: const Text('Move to'),
                                  value: 'move_to'),
                              new PopupMenuItem<String>(
                                  child: const Text('Auto detect category'),
                                  value: 'auto_detect_category'),
                              new PopupMenuItem<String>(
                                  child: Text(_appSort == AppSort.hidden
                                      ? 'Un-Hide'
                                      : 'Hide'),
                                  value: 'hide'),
                            ],
                        onSelected: (dynamic val) async {
                          switch (val) {
                            case 'move_to':
                              var categories = await _db.getCategories(types: [
                                CategoryItem.TYPE_NONE,
                                CategoryItem.TYPE_CUSTOM
                              ]);
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => CategorySelectPage(
                                      categories: categories,
                                      multiSelect: false,
                                      onSelect: onCategorySelected),
                                ),
                              );
                              break;
                            case 'auto_detect_category':
                              _isCategorizing = new Completer<Null>();
                              _refreshIndicatorKey.currentState!.show();
                              var changed =
                                  await _db.autoDetectCategory(_selectedApps());
                              if (changed) {
                                await loadCategories(force: true);
                                await loadSelectedApps();
                              }
                              _isCategorizing!.complete();
                              _isCategorizing = null;
                              _toggleSelecting();
                              break;
                            case 'hide':
                              await _db.toggleHideApps(
                                  _selectedApps(), _appSort != AppSort.hidden);
                              await loadCategories(force: true);
                              await loadSelectedApps();
                              _toggleSelecting();
                              break;
                          }
                        })
                    : IconButton(
                        icon: Icon(Icons.settings),
                        onPressed: () {
                          Navigator.pushNamed(context, '/settings');
                        },
                      ),
              if (_isCategoryHome)
                PopupMenuButton<CategoryIconStyle>(
                  tooltip: 'Category icon style',
                  icon: const Icon(Icons.palette_outlined),
                  onSelected: _setCategoryIconStyle,
                  itemBuilder: (context) => [
                    PopupMenuItem<CategoryIconStyle>(
                      height: 42,
                      value: CategoryIconStyle.color,
                      child: Row(
                        children: [
                          SizedBox(
                            width: 24,
                            child: _categoryIconStyle == CategoryIconStyle.color
                                ? const Text('✓',
                                    style: TextStyle(fontSize: 18))
                                : null,
                          ),
                          const SizedBox(width: 8),
                          const Text('Color icons'),
                        ],
                      ),
                    ),
                    PopupMenuItem<CategoryIconStyle>(
                      height: 42,
                      value: CategoryIconStyle.whiteOutline,
                      child: Row(
                        children: [
                          SizedBox(
                            width: 24,
                            child: _categoryIconStyle ==
                                    CategoryIconStyle.whiteOutline
                                ? const Text('✓',
                                    style: TextStyle(fontSize: 18))
                                : null,
                          ),
                          const SizedBox(width: 8),
                          const Text('White outline'),
                        ],
                      ),
                    ),
                    PopupMenuItem<CategoryIconStyle>(
                      height: 42,
                      value: CategoryIconStyle.blackOutline,
                      child: Row(
                        children: [
                          SizedBox(
                            width: 24,
                            child: _categoryIconStyle ==
                                    CategoryIconStyle.blackOutline
                                ? const Text('✓',
                                    style: TextStyle(fontSize: 18))
                                : null,
                          ),
                          const SizedBox(width: 8),
                          const Text('Black outline'),
                        ],
                      ),
                    ),
                  ],
                ),
              if (_isCategoryHome)
                IconButton(
                  tooltip: 'Settings',
                  icon: Icon(Icons.settings),
                  onPressed: () => Navigator.pushNamed(context, '/settings'),
                ),
            ],
          ),
          drawer: leftDrawer,
          endDrawer: rightDrawer,
          bottomNavigationBar: _isSearching
              ? Transform.translate(
                  offset: Offset(
                      0.0, -1 * MediaQuery.of(context).viewInsets.bottom),
                  child: BottomAppBar(
                    child: Container(
                      margin: EdgeInsets.only(left: 16.0),
                      child: TextField(
                        autofocus: true,
                        onChanged: (text) {
                          setState(() {
                            _searchKey = text;
                          });
                        },
                        decoration: InputDecoration(
                            hintText: 'Search apps',
                            prefixIcon: Icon(
                              Icons.search,
                              size: 28.0,
                            ),
                            suffixIcon: IconButton(
                                icon: Icon(Icons.clear),
                                onPressed: () {
                                  setState(() {
                                    _searchKey = '';
                                    _isSearching = false;
                                  });
                                  _focusNode.requestFocus();
                                })),
                      ),
                    ),
                  ))
              : null,
          body: RawKeyboardListener(
            onKey: _handleKeyEvent,
            child: RefreshIndicator(
              key: _refreshIndicatorKey,
              onRefresh: _loadApps,
              child: _isCategoryHome
                  ? CategoryHomePage(
                      categories: _categories,
                      apps: _apps,
                      showGames: _showGames,
                      iconStyle: _categoryIconStyle,
                      onFilterChanged: _setCategoryFilter,
                      onCategorySelected: setCategory,
                    )
                  : AppGrid(apps: filteredApps()),
            ),
            focusNode: _focusNode,
            autofocus: true,
          ),
          floatingActionButton: _isCategoryHome
              ? null
              : Container(
                  padding: MediaQuery.of(context).viewInsets.bottom > 0
                      ? EdgeInsets.only(bottom: 42.0)
                      : null,
                  child: FloatingActionButton(
                    onPressed: () {
                      if (_isSearching) {
                        Util.launchPlayStoreSearch(_searchKey!);
                      } else {
                        _focusNode.unfocus();
                        setState(() {
                          _isSearching = true;
                        });
                      }
                    },
                    child: _isSearching
                        ? Container(
                            width: 32,
                            height: 32,
                            child: Image.asset(Util.asset(
                                'assets/app_play_store.png',
                                reverse: false,
                                initial: 'dark',
                                append: 'black')))
                        : Icon(Icons.search),
                  ))), // This trailing comma makes auto-formatting nicer for build methods.
    );
  }
}
