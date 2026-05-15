import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_svg/flutter_svg.dart';
import 'package:finalmockup/models/category_model.dart';
import 'package:finalmockup/models/category_names_model.dart';
import 'search_page.dart';
import 'home_banner.dart';
import 'package:finalmockup/models/nearby.dart';
import 'ads_banner.dart';
import 'package:finalmockup/models/quickaction.dart';
import 'splashscreen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  PaintingBinding.instance.imageCache.maximumSize = 300;

  PaintingBinding.instance.imageCache.maximumSizeBytes = 100 * 1024 * 1024;
  await CategoryService.init(); // 🔥 preload cache

  runApp(const MyApp());
}

/* =======================
   CATEGORY SERVICE (CACHE)
======================= */
class CategoryService {
  static List<CategoryModel>? _cache;

  static Future<void> init() async {
    _cache = await fetchCategories();
  }

  static Future<List<CategoryModel>> fetchCategories() async {
    if (_cache != null) return _cache!;

    final response = await http.get(
      Uri.parse(
        'https://negocioapi-awh0gkb4gugdgbcb.southindia-01.azurewebsites.net/negocio/getCategories?showuiorder=0',
      ),
    );

    final List data = jsonDecode(response.body);

    _cache = data.map((e) => CategoryModel.fromJson(e)).toList();
    return _cache!;
  }
}

/* =======================
   APP ROOT
======================= */
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: const SplashScreen(),
    );
  }
}

/* =======================
   HOME PAGE
======================= */

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // ✅ PULL TO REFRESH
  Future<void> _refreshPage() async {
    try {
      // ✅ CLEAR CACHE
      CategoryService._cache = null;

      // ✅ RELOAD DATA
      await CategoryService.fetchCategories();

      // ✅ OPTIONAL DELAY
      await Future.delayed(const Duration(milliseconds: 600));

      if (mounted) {
        setState(() {});
      }
    } catch (e) {
      debugPrint("REFRESH ERROR: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: const BottomNavBar(),
      body: SafeArea(
        child: Column(
          children: [
            // ✅ FIXED TOP BAR
            const TopBar(),

            // ✅ SCROLLABLE + REFRESH
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refreshPage,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: Column(
                    children: const [
                      AnimatedSearchBox(),
                      AdsBannerWidget(),
                      CategoryGrid(),
                      SizedBox(height: 10),
                      BannerSlider(),
                      SizedBox(height: 10),
                      ProductsSection(),
                      QuickActionsRow(),
                    ],
                  ),
                ),
              ),
            ),

            // ✅ FIXED PRODUCTS SECTION
          ],
        ),
      ),
    );
  }
}

/* =======================
   SEARCH BOX (OPTIMIZED)
======================= */
class AnimatedSearchBox extends StatefulWidget {
  const AnimatedSearchBox({super.key});

  @override
  State<AnimatedSearchBox> createState() => _AnimatedSearchBoxState();
}

/// ===========================================
/// API SERVICE
/// ===========================================
class CategoryNameService {
  static Future<List<CategoryNameModel>> fetchCategories() async {
    final url = Uri.parse(
      'https://negocioapi-awh0gkb4gugdgbcb.southindia-01.azurewebsites.net/negocio/getCategoryNames?showuiorder=1',
    );

    final response = await http.get(url);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);

      return List<CategoryNameModel>.from(
        data.map((x) => CategoryNameModel.fromJson(x)),
      );
    } else {
      throw Exception('Failed to load categories');
    }
  }
}

class _AnimatedSearchBoxState extends State<AnimatedSearchBox> {
  final controller = TextEditingController();

  List<CategoryNameModel> allCategoryNames = [];
  List<CategoryNameModel> suggestions = [];

  Timer? debounce;
  Timer? hintTimer;

  List<String> hints = [];

  int index = 0;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    allCategoryNames = await CategoryNameService.fetchCategories();

    hints = allCategoryNames
        .map((e) => e.name.trim())
        .where((e) => e.isNotEmpty)
        .toSet()
        .toList();

    if (hints.isNotEmpty) {
      startHintAnimation();
    }

    if (mounted) {
      setState(() {});
    }
  }

  void startHintAnimation() {
    hintTimer?.cancel();

    hintTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (!mounted || hints.isEmpty) return;

      setState(() {
        index++;

        // 👇 RESET TO FIRST ITEM
        if (index >= hints.length) {
          index = 0;
        }
      });
    });
  }

  void onSearch(String value) {
    debounce?.cancel();

    debounce = Timer(const Duration(milliseconds: 250), () {
      if (value.isEmpty) {
        setState(() => suggestions = []);
        return;
      }

      final result = allCategoryNames.where((e) {
        return e.name.toLowerCase().contains(value.toLowerCase());
      }).toList();

      setState(() {
        suggestions = result;
      });
    });
  }

  @override
  void dispose() {
    controller.dispose();
    debounce?.cancel();
    hintTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentHint =
        hints.isNotEmpty && index < hints.length ? hints[index] : "Search";

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SearchPage(categories: allCategoryNames),
                ),
              );
            },
            child: AbsorbPointer(
                child: TextField(
              controller: controller,
              readOnly: true, // ✅ Prevent keyboard & editing
              showCursor: false, // ✅ Hide cursor
              enableInteractiveSelection: false, // ✅ Disable selection
              focusNode: FocusNode(canRequestFocus: false), // ✅ Prevent focus
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: "Search $currentHint",
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
              ),
            )),
          ),
        ),
      ],
    );
  }
}

/* =======================
   TOP BAR (OPTIMIZED LOCATION)
======================= */
class TopBar extends StatefulWidget {
  const TopBar({super.key});

  @override
  State<TopBar> createState() => _TopBarState();
}

class _TopBarState extends State<TopBar> {
  String title = "Detecting location...";

  List<Map<String, dynamic>> areas = [];
  bool loadingAreas = false;
  bool locating = false;

  String? cachedLocation;

  Timer? _locationTimer;
  Position? lastPosition;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadLocation();
      _fetchAreas();
      _startAutoRefresh(minutes: 5); // 🔥 AUTO REFRESH
    });
  }

  // =========================
  // 🔁 AUTO REFRESH LOCATION
  // =========================
  void _startAutoRefresh({int minutes = 5}) {
    _locationTimer?.cancel();

    _locationTimer = Timer.periodic(
      Duration(minutes: minutes),
      (timer) async {
        await _loadLocation();
      },
    );
  }

  void _stopAutoRefresh() {
    _locationTimer?.cancel();
    _locationTimer = null;
    //test
  }

  @override
  void dispose() {
    _stopAutoRefresh();
    super.dispose();
  }

  // =========================
  // 📍 MAIN LOCATION
  // =========================
  Future<void> _loadLocation() async {
    try {
      setState(() => locating = true);

      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        await Geolocator.openLocationSettings();
        await _loadFromIP();
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        await Geolocator.openAppSettings();
        await _loadFromIP();
        return;
      }

      Position pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );

      // =========================
      // 🚀 SKIP UPDATE IF NO MOVE
      // =========================
      if (lastPosition != null) {
        double distance = Geolocator.distanceBetween(
          lastPosition!.latitude,
          lastPosition!.longitude,
          pos.latitude,
          pos.longitude,
        );

        if (distance < 50) {
          setState(() => locating = false);
          return;
        }
      }

      lastPosition = pos;
      AppLocation.latitude = pos.latitude.toString();
      AppLocation.longitude = pos.longitude.toString();
      await _setAddress(pos.latitude, pos.longitude);
    } catch (e) {
      debugPrint("GPS ERROR: $e");
      await _loadFromIP();
    }
  }

  // =========================
  // 🌍 IP FALLBACK
  // =========================
  Future<void> _loadFromIP() async {
    try {
      final res = await http.get(Uri.parse('http://ip-api.com/json'));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);

        String city = data['city'] ?? '';
        String region = data['regionName'] ?? '';
        String zip = data['zip'] ?? '';
        AppLocation.city = city;
        AppLocation.state = region;
        AppLocation.zip = zip;
        String locationText = "$city, $region, $zip"
            .replaceAll(RegExp(r'^,+'), '')
            .replaceAll(RegExp(r',+'), ',')
            .replaceAll(RegExp(r',$'), '');

        setState(() {
          title = locationText.isEmpty ? "Current Location" : locationText;
          cachedLocation = title;
          locating = false;
        });
      } else {
        setState(() {
          title = "Location unavailable";
          locating = false;
        });
      }
    } catch (e) {
      debugPrint("IP LOCATION ERROR: $e");
      setState(() {
        title = "Location unavailable";
        locating = false;
      });
    }
  }

  // =========================
  // 📌 REVERSE GEOCODING
  // =========================
  Future<void> _setAddress(double lat, double lng) async {
    try {
      List<Placemark> places = await placemarkFromCoordinates(lat, lng);

      if (places.isNotEmpty) {
        final p = places.first;

        String locationText =
            "${p.subLocality ?? ''}, ${p.locality ?? ''}, ${p.postalCode ?? ''}"
                .trim()
                .replaceAll(RegExp(r'^,+'), '')
                .replaceAll(RegExp(r',+'), ',')
                .replaceAll(RegExp(r',$'), '');

        AppLocation.subLocality = p.subLocality ?? "";
        AppLocation.city = p.locality ?? "";
        AppLocation.zip = p.postalCode ?? "";

        setState(() {
          title = locationText.isEmpty ? "Current Location" : locationText;
          cachedLocation = title;
          locating = false;
        });
      } else {
        await _loadFromIP();
      }
    } catch (e) {
      debugPrint("GEOCODING ERROR: $e");
      await _loadFromIP();
    }
  }

  // =========================
  // 🌐 API CALL (AREAS)
  // =========================
  Future<void> _fetchAreas() async {
    try {
      setState(() => loadingAreas = true);

      final response = await http.get(
        Uri.parse(
          "https://negocioapi-awh0gkb4gugdgbcb.southindia-01.azurewebsites.net/negocio/getLocations",
        ),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        setState(() {
          areas = List<Map<String, dynamic>>.from(data);
          loadingAreas = false;
        });
      } else {
        setState(() => loadingAreas = false);
      }
    } catch (e) {
      debugPrint("AREAS ERROR: $e");
      setState(() => loadingAreas = false);
    }
  }

  // =========================
  // 👆 TAP ACTION
  // =========================
  void _onTapTopBar() async {
    if (areas.isNotEmpty) {
      final result = await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => AreasPage(areas: areas)),
      );

      if (result != null) {
        setState(() {
          title = "📍 ${result["locationname"]}";
          cachedLocation = title;
        });
      }
    }
  }

  // =========================
  // UI
  // =========================
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: _onTapTopBar,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            const Icon(Icons.location_on, color: Colors.red),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Stack(
              alignment: Alignment.center,
              children: [
                IconButton(
                  tooltip: "Current Location",
                  icon: const Icon(Icons.my_location),
                  onPressed: locating
                      ? null
                      : () async {
                          cachedLocation = null;
                          await _loadLocation();
                        },
                ),
                if (locating)
                  const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/* =======================
   CATEGORY GRID
======================= */

class CategoryGrid extends StatefulWidget {
  const CategoryGrid({super.key});

  @override
  State<CategoryGrid> createState() => _CategoryGridState();
}

class _CategoryGridState extends State<CategoryGrid> {
  List<CategoryModel> categories = [];
  List<CategoryNameModel> allCategoryNames = [];
  List<String> strCategoryNames = [];
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    categories = await CategoryService.fetchCategories();
    strCategoryNames = categories.map((e) => e.name.trim()).toList();
    allCategoryNames =
        strCategoryNames.map((e) => CategoryNameModel(name: e)).toList();
    if (mounted) {
      setState(() {});
    }
  }

  // 👇 POPUP
  void showCategoryPopup(CategoryModel item) {
    showDialog(
      context: context,
      builder: (_) {
        return Dialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 24,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          child: Container(
            width: double.maxFinite,
            padding: const EdgeInsets.all(20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // 👇 ICON
                  Container(
                      height: 90,
                      width: 90,
                      padding: const EdgeInsets.all(18),
                      child: SizedBox(
                        height: 90,
                        width: 90,
                        child: item.imageurl.toLowerCase().endsWith('.svg')
                            ? SvgPicture.network(
                                item.imageurl,
                                fit: BoxFit.cover,
                                placeholderBuilder: (context) => const Center(
                                  child: SizedBox(
                                    width: 25,
                                    height: 25,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                ),
                                errorBuilder: (context, error, stackTrace) {
                                  return const Icon(
                                    Icons.image_not_supported,
                                    size: 28,
                                    color: Colors.grey,
                                  );
                                },
                              )

                            // ✅ PNG/JPG/WEBP SUPPORT
                            : Image.network(
                                item.imageurl,
                                fit: BoxFit.contain,
                                loadingBuilder: (context, child, progress) {
                                  if (progress == null) return child;

                                  return const Center(
                                    child: SizedBox(
                                      width: 25,
                                      height: 25,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  );
                                },
                                errorBuilder: (context, error, stackTrace) {
                                  return const Icon(
                                    Icons.image_not_supported,
                                    size: 28,
                                    color: Colors.grey,
                                  );
                                },
                              ),
                      )),

                  const SizedBox(height: 20),

                  // 👇 TITLE
                  Text(
                    item.name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 10),

                  const Text(
                    "Explore businesses and services",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey, fontSize: 14),
                  ),

                  const SizedBox(height: 25),

                  // 👇 BUTTONS
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            Navigator.pop(context);
                          },
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text("Close"),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.pop(context);

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text("Opening ${item.name}")),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Text("Open"),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (categories.isEmpty) {
      return const Padding(
        padding: EdgeInsets.all(30),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    //final screenWidth = MediaQuery.of(context).size.width;

    int crossAxisCount = 4;

    // if (screenWidth > 1200) {
    //   crossAxisCount = 6;
    // } else if (screenWidth > 800) {
    //   crossAxisCount = 5;
    // } else if (screenWidth > 600) {
    //   crossAxisCount = 4;
    // } else {
    //   crossAxisCount = 3;
    // }

    return Padding(
      padding: const EdgeInsets.all(2),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: categories.length,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: 0,
          mainAxisSpacing: 0,
          // childAspectRatio: 0.95,

          childAspectRatio:
              MediaQuery.of(context).orientation == Orientation.landscape
                  ? 1.3
                  : 1.05,
        ),
        itemBuilder: (_, i) {
          final item = categories[i];

          return InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              if (item.name.toLowerCase().contains("more")) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SearchPage(categories: allCategoryNames),
                  ),
                );
              } else {
                showCategoryPopup(item);
              }
            },
            child: Padding(
              padding: EdgeInsets.zero,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  // ✅ ICON
                  SizedBox(
                    height: 52,
                    width: 52,
                    child: (item.imageurl.toString().trim().isNotEmpty)
                        ? item.imageurl.toLowerCase().endsWith('.svg')

                            // ✅ SVG IMAGE
                            ? SvgPicture.network(
                                item.imageurl,
                                fit: BoxFit.contain,
                                placeholderBuilder: (context) => const Center(
                                  child: SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                ),
                                errorBuilder: (context, error, stackTrace) {
                                  return const Icon(
                                    Icons.broken_image,
                                    color: Colors.grey,
                                  );
                                },
                              )

                            // ✅ PNG / JPG / WEBP
                            : Image.network(
                                item.imageurl,
                                fit: BoxFit.contain,
                                loadingBuilder: (context, child, progress) {
                                  if (progress == null) return child;

                                  return const Center(
                                    child: SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  );
                                },
                                errorBuilder: (context, error, stackTrace) {
                                  return const Icon(
                                    Icons.broken_image,
                                    color: Colors.grey,
                                  );
                                },
                              )
                        : const Icon(
                            Icons.category,
                            size: 34,
                            color: Colors.grey,
                          ),
                  ),

                  const SizedBox(height: 2),

                  // ✅ TITLE
                  Flexible(
                    child: Text(
                      item.name,
                      textAlign: TextAlign.center,
                      softWrap: true,
                      maxLines: 3,
                      overflow: TextOverflow.visible,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        height: 1.1,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class NearbyService {
  static Future<Nearby> fetchNearby() async {
    final response = await http.get(
      Uri.parse(
        'https://negocioapi-awh0gkb4gugdgbcb.southindia-01.azurewebsites.net/negocio/getNearby',
      ),
    );

    if (response.statusCode == 200) {
      return Nearby.fromJson(
        jsonDecode(response.body),
      );
    } else {
      throw Exception('Failed to load nearby');
    }
  }
}

class NoScrollGlowBehavior extends ScrollBehavior {
  @override
  Widget buildOverscrollIndicator(
      BuildContext context, Widget child, ScrollableDetails details) {
    return child; // removes glow + dots effect
  }
}
/* =========================
   DYNAMIC PRODUCTS SECTION
========================= */

class ProductsSection extends StatefulWidget {
  const ProductsSection({super.key});

  @override
  State<ProductsSection> createState() => _ProductsSectionState();
}

class _ProductsSectionState extends State<ProductsSection> {
  Nearby? nearby;

  bool isLoading = true;

  @override
  void initState() {
    super.initState();

    loadNearby();
  }

  Future<void> loadNearby() async {
    try {
      final response = await NearbyService.fetchNearby();

      setState(() {
        nearby = response;
        isLoading = false;
      });
    } catch (e) {
      debugPrint(e.toString());

      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (nearby == null ||
        nearby!.subNearbies == null ||
        nearby!.subNearbies!.isEmpty) {
      return const SizedBox();
    }

    return Column(
      children: nearby!.subNearbies!.map((category) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ================= CATEGORY HEADER =================
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ICON
                  if (category.iconimagepath != null &&
                      category.iconimagepath!.isNotEmpty)
                    Container(
                      height: 16,
                      width: 16,
                      margin: const EdgeInsets.only(right: 3),
                      child: category.iconimagepath != null &&
                              category.iconimagepath!.trim().isNotEmpty
                          ? category.iconimagepath!
                                  .toLowerCase()
                                  .endsWith('.svg')

                              // ✅ SVG IMAGE
                              ? SvgPicture.network(
                                  category.iconimagepath!,
                                  fit: BoxFit.contain,
                                  placeholderBuilder: (context) => const Center(
                                    child: SizedBox(
                                      width: 12,
                                      height: 12,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  ),
                                  errorBuilder: (context, error, stackTrace) {
                                    return const Icon(
                                      Icons.image_not_supported,
                                      size: 14,
                                      color: Colors.grey,
                                    );
                                  },
                                )

                              // ✅ PNG / JPG / WEBP
                              : Image.network(
                                  category.iconimagepath!,
                                  fit: BoxFit.contain,
                                  loadingBuilder: (context, child, progress) {
                                    if (progress == null) return child;

                                    return const Center(
                                      child: SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      ),
                                    );
                                  },
                                  errorBuilder: (_, __, ___) {
                                    return const Icon(
                                      Icons.image_not_supported,
                                      size: 18,
                                      color: Colors.grey,
                                    );
                                  },
                                )

                          // ✅ EMPTY IMAGE
                          : const Icon(
                              Icons.image_not_supported,
                              size: 18,
                              color: Colors.grey,
                            ),
                    ),

                  // TITLE + SUBTITLE
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          category.category ?? '',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (category.subTitle != null &&
                            category.subTitle!.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              category.subTitle!,
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ================= HORIZONTAL LIST =================
            SizedBox(
              height: 125,
              child: ScrollConfiguration(
                behavior: NoScrollGlowBehavior(),
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: category.items?.length ?? 0,
                  separatorBuilder: (_, __) => const SizedBox(width: 4),
                  itemBuilder: (context, index) {
                    final item = category.items![index];

                    return SizedBox(
                      width: MediaQuery.of(context).size.width / 4.3,
                      child: Column(
                        children: [
                          Container(
                            height: 70,
                            width: 70,
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: const [
                                BoxShadow(
                                  blurRadius: 8,
                                  offset: Offset(0, 3),
                                  color: Colors.black12,
                                ),
                              ],
                            ),
                            child: item.imageurl != null &&
                                    item.imageurl!.trim().isNotEmpty
                                ? item.imageurl!.toLowerCase().endsWith('.svg')
                                    ? SvgPicture.network(
                                        item.imageurl!,
                                        fit: BoxFit.cover,
                                      )
                                    : Image.network(
                                        item.imageurl!,
                                        fit: BoxFit.cover,
                                      )
                                : const Icon(Icons.broken_image),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 32,
                            child: Text(
                              item.nearbyName ?? '',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                height: 1.2,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),

            const SizedBox(height: 10),
          ],
        );
      }).toList(),
    );
  }
}

//Healthcare services

/* =======================
   BOTTOM NAV
======================= */
class BottomNavBar extends StatelessWidget {
  //const BottomNavBar({super.key});
  final int currentIndex;
  const BottomNavBar({
    super.key,
    this.currentIndex = 0,
  });

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      currentIndex: currentIndex,

      // ✅ TAB CLICK
      onTap: (index) {
        // ✅ Prevent same page refresh
        if (index == 0 && currentIndex != 0) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(
              builder: (_) => const HomePage(),
            ),
            (route) => false,
          );
        }

        // ✅ BUSINESS
        else if (index == 1) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Business Page"),
            ),
          );
        }

        // ✅ ACCOUNT
        else if (index == 2) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Account Page"),
            ),
          );
        }
      },

      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.home),
          label: "Home",
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.add),
          label: "Business",
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.person),
          label: "Account",
        ),
      ],
    );
  }
}

class AreasPage extends StatefulWidget {
  final List<Map<String, dynamic>> areas;

  const AreasPage({super.key, required this.areas});

  @override
  State<AreasPage> createState() => _AreasPageState();
}

class _AreasPageState extends State<AreasPage> {
  TextEditingController controller = TextEditingController();

  List<Map<String, dynamic>> filteredAreas = [];

  @override
  void initState() {
    super.initState();
    filteredAreas = widget.areas;
  }

  void _filter(String query) {
    setState(() {
      filteredAreas = widget.areas
          .where(
            (area) => area["locationname"].toString().toLowerCase().contains(
                  query.toLowerCase(),
                ),
          )
          .toList();
    });
  }

  void _selectArea(Map<String, dynamic> area) {
    Navigator.pop(context, area); // 👈 return selected area
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Select Area")),
      bottomNavigationBar: const BottomNavBar(currentIndex: 1),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: controller,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.search),
                labelText: "Search Area",
              ),
              onChanged: _filter,
            ),
            const SizedBox(height: 10),
            Expanded(
              child: filteredAreas.isEmpty
                  ? const Center(child: Text("No areas found"))
                  : ListView.builder(
                      itemCount: filteredAreas.length,
                      itemBuilder: (context, index) {
                        final area = filteredAreas[index];

                        return ListTile(
                          title: Text(area["locationname"]),
                          onTap: () => _selectArea(area),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class QuickActionsRow extends StatelessWidget {
  const QuickActionsRow({super.key});

  static const List<QuickAction> items = [
    QuickAction(
      title: "Near Me",
      subtitle: "See nearby places",
      icon: Icons.location_on,
      color: Colors.orange,
    ),
    QuickAction(
      title: "Top Rated",
      subtitle: "Best in your area",
      icon: Icons.star,
      color: Colors.purple,
    ),
    QuickAction(
      title: "Offers",
      subtitle: "Great deals",
      icon: Icons.local_offer,
      color: Colors.green,
    ),
    QuickAction(
      title: "Saved",
      subtitle: "Your favorites",
      icon: Icons.favorite,
      color: Colors.red,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 95,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemBuilder: (context, index) {
          final item = items[index];

          return Container(
            width: 160,
            margin: const EdgeInsets.only(right: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 8,
                )
              ],
            ),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundColor: item.color.withOpacity(0.15),
                  child: Icon(item.icon, color: item.color),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.subtitle,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                )
              ],
            ),
          );
        },
      ),
    );
  }
}

class AppLocation {
  static String city = "";
  static String state = "";
  static String zip = "";
  // static String locality = "";
  static String subLocality = "";
  static String latitude = "";
  static String longitude = "";
}
