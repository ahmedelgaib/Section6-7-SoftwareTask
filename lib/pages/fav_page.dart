import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/api_exception.dart';
import '../models/anime.dart';
import '../services/anime_service.dart';
import '../services/auth_service.dart';
import '../services/favourites_service.dart';
import '../widgets/anime_card.dart';
import '../widgets/app_drawer.dart';

/// Displays the logged-in user's favourite anime, loaded in a single request.
class FavPage extends StatefulWidget {
  const FavPage({super.key});

  @override
  State<FavPage> createState() => _FavPageState();
}

class _FavPageState extends State<FavPage> {
  List<Anime> _favAnimes = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadFavourites();
  }

  Future<void> _loadFavourites() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final ids = await FavouritesService.getFavouriteIds();
      if (!mounted) return;

      if (ids.isEmpty) {
        setState(() {
          _favAnimes = [];
          _isLoading = false;
        });
        return;
      }

      final animes = await AnimeService.getAnimeByIds(ids);
      if (!mounted) return;

      setState(() {
        _favAnimes = animes;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    }
  }

  Future<void> _removeFavourite(String animeId) async {
    await FavouritesService.removeFavourite(animeId);
    if (!mounted) return;
    setState(() {
      _favAnimes.removeWhere((anime) => anime.id == animeId);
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
        title: const Text("Favourites"),
        actions: [
          IconButton(
            tooltip: "Log out",
            onPressed: _logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      drawer: const AppDrawer(),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_errorMessage!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: _loadFavourites,
                child: const Text("Retry"),
              ),
            ],
          ),
        ),
      );
    }

    if (_favAnimes.isEmpty) {
      return const Center(child: Text("No favourites yet"));
    }

    return RefreshIndicator(
      onRefresh: _loadFavourites,
      child: GridView.builder(
        padding: const EdgeInsets.all(12),
        physics: const AlwaysScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 0.60,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
        ),
        itemCount: _favAnimes.length,
        itemBuilder: (context, index) {
          final anime = _favAnimes[index];
          return AnimeCard(
            anime: anime,
            isFavourite: true,
            onToggleFavourite: () => _removeFavourite(anime.id),
          );
        },
      ),
    );
  }
}
