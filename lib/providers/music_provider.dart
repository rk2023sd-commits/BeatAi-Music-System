import 'dart:convert';
import 'dart:math' as math;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';
import 'package:http/http.dart' as http;

class MusicProvider extends ChangeNotifier {
  final AudioPlayer _audioPlayer = AudioPlayer();
  
  bool isPlaying = false;
  bool isLoading = false;
  bool isHomeLoading = false;
  bool isRepeating = false;
  bool isShuffling = false;
  bool _isHandlingNext = false;
  int currentIndex = -1;
  
  String currentSongTitle = "";
  String currentSongArtist = "";
  String currentSongImage = "";
  
  Duration duration = Duration.zero;
  Duration position = Duration.zero;
  
  List<dynamic> homeTrendingSongs = [];
  List<dynamic> homeRecentSongs = [];
  List<dynamic> searchResults = [];
  List<dynamic> currentPlaylist = [];
  
  // Storage for user collections
  List<dynamic> favoriteSongs = [];
  Map<String, List<dynamic>> customPlaylists = {};

  MusicProvider() {
    _loadFromLocalStorage();
    
    _audioPlayer.playerStateStream.listen((state) {
      isPlaying = state.playing;
      notifyListeners();
      
      if (state.processingState == ProcessingState.completed) {
        if (!isRepeating && currentPlaylist.isNotEmpty && !_isHandlingNext) {
          _isHandlingNext = true;
          playNext().then((_) {
            // Short delay before unlocking to ensure player state has transitioned
            Future.delayed(const Duration(milliseconds: 500), () {
              _isHandlingNext = false;
            });
          });
        }
      }
    });
    
    _audioPlayer.durationStream.listen((d) {
      duration = d ?? Duration.zero;
      notifyListeners();
    });
    
    _audioPlayer.positionStream.listen((p) {
      position = p;
      notifyListeners();
    });
    
    _audioPlayer.setLoopMode(LoopMode.off);
    fetchHomeData();
  }

  // --- Local Storage Logic ---
  Future<void> _loadFromLocalStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final favStr = prefs.getString('favoriteSongs');
      if (favStr != null) {
        favoriteSongs = List<dynamic>.from(json.decode(favStr));
      }
      
      final pStr = prefs.getString('customPlaylists');
      if (pStr != null) {
        Map<String, dynamic> rawMap = json.decode(pStr);
        customPlaylists = rawMap.map((key, value) => MapEntry(key, List<dynamic>.from(value)));
      }
      notifyListeners();
    } catch (e) {
      debugPrint("Storage load error: $e");
    }
  }

  Future<void> _saveToLocalStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('favoriteSongs', json.encode(favoriteSongs));
      await prefs.setString('customPlaylists', json.encode(customPlaylists));
    } catch (e) {
      debugPrint("Storage save error: $e");
    }
  }

  // --- Favorites Logic ---
  bool isFavorite(dynamic song) {
    if (song == null || song['id'] == null) return false;
    return favoriteSongs.any((s) => s['id'] == song['id']);
  }

  void toggleFavorite(dynamic song) {
    if (song == null || song['id'] == null) return;
    if (isFavorite(song)) {
      favoriteSongs.removeWhere((s) => s['id'] == song['id']);
    } else {
      favoriteSongs.add(song);
    }
    _saveToLocalStorage();
    notifyListeners();
  }

  // --- Playlist Logic ---
  void createPlaylist(String name) {
    if (!customPlaylists.containsKey(name) && name.trim().isNotEmpty) {
      customPlaylists[name] = [];
      _saveToLocalStorage();
      notifyListeners();
    }
  }

  void addToPlaylist(String name, dynamic song) {
    if (customPlaylists.containsKey(name)) {
      if (!customPlaylists[name]!.any((s) => s['id'] == song['id'])) {
        customPlaylists[name]!.add(song);
        _saveToLocalStorage();
        notifyListeners();
      }
    }
  }

  void deletePlaylist(String name) {
    customPlaylists.remove(name);
    _saveToLocalStorage();
    notifyListeners();
  }

  // --- Network Logic ---
  Future<void> fetchHomeData() async {
    isHomeLoading = true;
    notifyListeners();
    
    try {
      // Fetch Trending Hits
      final targetUrl1 = "https://jiosaavn-api-privatecvc2.vercel.app/search/songs?query=trending hits bollywood&limit=20";
      final url1 = kIsWeb ? "http://127.0.0.1:8080/?url=${Uri.encodeComponent(targetUrl1)}" : targetUrl1;
      final response1 = await http.get(Uri.parse(url1));
      
      if (response1.statusCode == 200) {
        final data = json.decode(response1.body);
        if (data['data'] != null) {
           homeTrendingSongs = data['data']['results'] ?? [];
        }
      }

      // Fetch Recent Releases (Different Query)
      final targetUrl2 = "https://jiosaavn-api-privatecvc2.vercel.app/search/songs?query=latest punjabi hits&limit=20";
      final url2 = kIsWeb ? "http://127.0.0.1:8080/?url=${Uri.encodeComponent(targetUrl2)}" : targetUrl2;
      final response2 = await http.get(Uri.parse(url2));
      
      if (response2.statusCode == 200) {
        final data = json.decode(response2.body);
        if (data['data'] != null) {
           homeRecentSongs = data['data']['results'] ?? [];
        }
      }
    } catch (e) {
      debugPrint("Home fetch error: $e");
    } finally {
      isHomeLoading = false;
      notifyListeners();
    }
  }

  Future<void> searchSongs(String query) async {
    isLoading = true;
    notifyListeners();
    
    try {
      final targetUrl = "https://jiosaavn-api-privatecvc2.vercel.app/search/songs?query=${Uri.encodeComponent(query)}&limit=40";
      final url = kIsWeb ? Uri.parse("http://127.0.0.1:8080/?url=${Uri.encodeComponent(targetUrl)}") : Uri.parse(targetUrl);
      
      final response = await http.get(url);
      
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['data'] != null) {
           searchResults = data['data']['results'] ?? [];
        }
      }
    } catch (e) {
      debugPrint("Search error: $e");
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  // --- Playback Logic ---
  Future<void> playSong(dynamic song, List<dynamic> playlistContext) async {
    try {
      isLoading = true;
      currentPlaylist = playlistContext;
      
      currentSongTitle = song['name'] ?? 'Unknown';
      currentSongArtist = song['primaryArtists'] ?? 'Unknown';
      
      currentIndex = currentPlaylist.indexWhere((s) => s['id'] == song['id']);
      
      var images = song['image'] as List?;
      if (images != null && images.isNotEmpty) {
        currentSongImage = images.last['link'] ?? '';
      }
      
      notifyListeners();
      
      var downloadLinks = song['downloadUrl'] as List?;
      if (downloadLinks != null && downloadLinks.isNotEmpty) {
        String audioUrl = downloadLinks.last['link'];
        await _audioPlayer.stop();
        final audioSource = AudioSource.uri(
          Uri.parse(audioUrl),
          tag: MediaItem(
            id: song['id']?.toString() ?? audioUrl,
            title: currentSongTitle,
            artist: currentSongArtist,
            artUri: currentSongImage.isNotEmpty ? Uri.parse(currentSongImage) : null,
          ),
        );
        await _audioPlayer.setAudioSource(audioSource);
        _audioPlayer.play();
      }
    } catch (e) {
      debugPrint("Play error: $e");
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _vibeMatchNext() async {
    try {
      // Clean artist name (take only first artist if there are multiple separated by commas)
      String artist = currentSongArtist.split(',').first.trim();
      if (artist.isEmpty || artist.toLowerCase() == 'unknown') {
        artist = "trending hits"; // Fallback
      }
      
      final query = artist; // Match the vibe by finding more songs from the primary artist
      final targetUrl = "https://jiosaavn-api-privatecvc2.vercel.app/search/songs?query=${Uri.encodeComponent(query)}&limit=15";
      final url = kIsWeb ? "http://127.0.0.1:8080/?url=${Uri.encodeComponent(targetUrl)}" : targetUrl;
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['data'] != null && data['data']['results'] != null) {
           List<dynamic> newSongs = data['data']['results'];
           // Filter out songs we already have in the playlist
           List<dynamic> filtered = newSongs.where((ns) => !currentPlaylist.any((cs) => cs['id'] == ns['id'])).toList();
           
           if (filtered.isNotEmpty) {
             currentPlaylist.addAll(filtered);
             // Play the newly appended song
             await playSong(currentPlaylist[currentIndex + 1], currentPlaylist);
             return; // Success
           }
        }
      }
      
      // Fallback if no new artist songs found: Just pick a random song from Trending
      if (homeTrendingSongs.isNotEmpty) {
        final random = math.Random();
        int nextIndex = random.nextInt(homeTrendingSongs.length);
        currentPlaylist.add(homeTrendingSongs[nextIndex]);
        await playSong(currentPlaylist[currentIndex + 1], currentPlaylist);
      }
    } catch(e) {
      debugPrint("Vibe match error: $e");
    }
  }

  bool _isUserPlaylist() {
    if (currentPlaylist == favoriteSongs) return true;
    for (var list in customPlaylists.values) {
      if (currentPlaylist == list) return true;
    }
    return false;
  }

  Future<void> playNext() async {
    if (currentPlaylist.isEmpty) return;
    if (isShuffling) {
      final random = math.Random();
      int nextIndex = random.nextInt(currentPlaylist.length);
      if (currentPlaylist.length > 1 && nextIndex == currentIndex) {
        nextIndex = (nextIndex + 1) % currentPlaylist.length;
      }
      await playSong(currentPlaylist[nextIndex], currentPlaylist);
    } else if (currentIndex != -1 && currentIndex < currentPlaylist.length - 1) {
      await playSong(currentPlaylist[currentIndex + 1], currentPlaylist);
    } else if (currentIndex == currentPlaylist.length - 1) {
      // Reached the end of the playlist
      if (_isUserPlaylist()) {
        // Loop back to the first song for favorites and custom playlists
        await playSong(currentPlaylist[0], currentPlaylist);
      } else {
        // Vibe match: load similar songs for trending/search results
        await _vibeMatchNext();
      }
    }
  }

  Future<void> playPrevious() async {
    if (currentPlaylist.isEmpty) return;
    if (isShuffling) {
      final random = math.Random();
      int nextIndex = random.nextInt(currentPlaylist.length);
      if (currentPlaylist.length > 1 && nextIndex == currentIndex) {
        nextIndex = (nextIndex + 1) % currentPlaylist.length;
      }
      await playSong(currentPlaylist[nextIndex], currentPlaylist);
    } else if (currentIndex > 0) {
      await playSong(currentPlaylist[currentIndex - 1], currentPlaylist);
    }
  }

  void toggleShuffle() {
    isShuffling = !isShuffling;
    notifyListeners();
  }

  void toggleRepeat() {
    isRepeating = !isRepeating;
    _audioPlayer.setLoopMode(isRepeating ? LoopMode.one : LoopMode.off);
    notifyListeners();
  }

  void seek(Duration pos) {
    _audioPlayer.seek(pos);
  }

  void togglePlayPause() {
    if (_audioPlayer.playing) {
      _audioPlayer.pause();
    } else {
      _audioPlayer.play();
    }
  }

  void stop() {
    _audioPlayer.stop();
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }
}
