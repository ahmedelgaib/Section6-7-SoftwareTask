import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/api_exception.dart';
import '../models/anime.dart';
import '../services/anime_service.dart';
import '../services/auth_service.dart';
import '../services/favourites_service.dart';
import '../widgets/anime_card.dart';
import '../widgets/app_drawer.dart';

/// Main anime discovery page with search, status filtering, pull-to-refresh,
/// and infinite-scroll pagination.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();

  final List<Anime> _animes = [];
  Set<String> _favouriteIds = {};

  int _offset = 0;
  int _totalCount = 0;
  bool _isLoading = false;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  String? _errorMessage;
  String _searchQuery = "";
  String? _selectedStatus;

  @override
  void initState() {
    super.initState();
    debugPrint("Home: initState");
    _loadInitial();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels + 200 >= position.maxScrollExtent) {
      _loadMore();
    }
  }

  Future<void> _loadInitial() async {
    if (_isLoading) return;
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _offset = 0;
      _hasMore = true;
    });

    try {
      final results = await Future.wait([
        AnimeService.getAnimeList(
          offset: 0,
          searchQuery: _searchQuery,
          status: _selectedStatus,
        ),
        FavouritesService.getFavouriteIds(),
      ]);

      if (!mounted) return;

      final page = results[0] as AnimePageResult;
      final favIds = results[1] as List<String>;

      setState(() {
        _animes
          ..clear()
          ..addAll(page.animes);
        _favouriteIds = favIds.toSet();
        _hasMore = page.hasMore;
        _totalCount = page.totalCount;
        _offset = page.animes.length;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
      if (_animes.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    }
  }

  Future<void> _loadMore() async {
    if (_isLoading || _isLoadingMore || !_hasMore) return;

    setState(() => _isLoadingMore = true);

    try {
      final page = await AnimeService.getAnimeList(
        offset: _offset,
        searchQuery: _searchQuery,
        status: _selectedStatus,
      );

      if (!mounted) return;
      setState(() {
        _animes.addAll(page.animes);
        _hasMore = page.hasMore;
        _offset += page.animes.length;
        _isLoadingMore = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingMore = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
    }
  }

  void _applySearch() {
    final query = _searchController.text.trim();
    if (query == _searchQuery) return;
    _searchQuery = query;
    _loadInitial();
  }

  void _clearSearch() {
    _searchController.clear();
    if (_searchQuery.isEmpty) return;
    _searchQuery = "";
    _loadInitial();
  }

  void _selectStatus(String? status) {
    if (_selectedStatus == status) return;
    _selectedStatus = status;
    _loadInitial();
  }

  Future<void> _toggleFavourite(String animeId) async {
    final isNowFav = await FavouritesService.toggleFavourite(animeId);
    if (!mounted) return;
    setState(() {
      if (isNowFav) {
        _favouriteIds.add(animeId);
      } else {
        _favouriteIds.remove(animeId);
      }
    });
  }

  Future<void> _logout() async {
    await AuthService.logout();
    if (!mounted) return;
    context.go("/login");
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("MyAnime"),
        actions: [
          IconButton(
            tooltip: "Log out",
            onPressed: _logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      drawer: const AppDrawer(),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _applySearch(),
              onChanged: (value) {
                setState(() {});
                if (value.trim().isEmpty && _searchQuery.isNotEmpty) {
                  _searchQuery = "";
                  _loadInitial();
                }
              },
              decoration: InputDecoration(
                hintText: "Search anime...",
                prefixIcon: const Icon(Icons.search),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_searchController.text.isNotEmpty)
                      IconButton(
                        tooltip: "Clear search",
                        onPressed: _clearSearch,
                        icon: const Icon(Icons.clear),
                      ),
                    IconButton(
                      tooltip: "Search",
                      onPressed: _applySearch,
                      icon: const Icon(Icons.arrow_forward),
                    ),
                  ],
                ),
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                FilterChip(
                  label: const Text("All"),
                  selected: _selectedStatus == null,
                  onSelected: (_) => _selectStatus(null),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text("Upcoming"),
                  selected: _selectedStatus == "upcoming",
                  onSelected: (_) => _selectStatus("upcoming"),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading && _animes.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null && _animes.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _loadInitial,
                child: const Text("Retry"),
              ),
            ],
          ),
        ),
      );
    }

    if (_animes.isEmpty) {
      final emptyMessage = (_searchQuery.isNotEmpty && _totalCount == 0)
          ? 'No results for "$_searchQuery"'
          : "No anime found";
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(emptyMessage, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _loadInitial,
                child: const Text("Retry"),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadInitial,
      child: CustomScrollView(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.all(12),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 0.60,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final anime = _animes[index];
                  return AnimeCard(
                    anime: anime,
                    isFavourite: _favouriteIds.contains(anime.id),
                    onToggleFavourite: () => _toggleFavourite(anime.id),
                  );
                },
                childCount: _animes.length,
              ),
            ),
          ),
          if (_isLoadingMore)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
        ],
      ),
    );
  }
}
