import 'package:finalmockup/models/banner_model.dart';
import 'package:carousel_slider/carousel_slider.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:cached_network_image/cached_network_image.dart';

class BannerSlider extends StatefulWidget {
  const BannerSlider({super.key});

  @override
  State<BannerSlider> createState() => _BannerSliderState();
}

class _BannerSliderState extends State<BannerSlider> {
  List<BannerModel> banners = [];

  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final data = await BannerService.fetchBanners();

      if (!mounted) return;

      setState(() {
        banners = data;
        loading = false;
      });

      // preload images
      for (final item in banners) {
        precacheImage(
          CachedNetworkImageProvider(item.bannerimageurl),
          context,
        );
      }
    } catch (e) {
      debugPrint(e.toString());

      if (!mounted) return;

      setState(() {
        banners = [];
        loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // while loading
    if (loading) {
      return const SizedBox.shrink();
    }

    // ✅ HIDE BANNER IF API RETURNS EMPTY
    if (banners.isEmpty) {
      return const SizedBox.shrink();
    }

    // ✅ SHOW BANNER ONLY IF DATA EXISTS
    return CarouselSlider.builder(
      itemCount: banners.length,
      options: CarouselOptions(
        height: 170,
        autoPlay: true,
        enlargeCenterPage: true,
        viewportFraction: 0.94,
      ),
      itemBuilder: (_, i, __) {
        final item = banners[i];

        return AspectRatio(
          aspectRatio: 16 / 7,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: CachedNetworkImage(
              imageUrl: item.bannerimageurl,
              fit: BoxFit.cover,
              placeholder: (context, url) {
                return Container(
                  color: Colors.grey.shade200,
                  child: const Center(
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                );
              },
              errorWidget: (context, url, error) {
                return Container(
                  color: Colors.grey.shade300,
                  child: const Icon(Icons.broken_image),
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class BannerService {
  static List<BannerModel>? _cache;

  static Future<List<BannerModel>> fetchBanners() async {
    // ✅ RETURN CACHE
    if (_cache != null) return _cache!;

    final response = await http.get(
      Uri.parse(
        "https://negocioapi-awh0gkb4gugdgbcb.southindia-01.azurewebsites.net/negocio/getBannerDetails",
      ),
    );

    if (response.statusCode == 200) {
      final List data = jsonDecode(response.body);

      _cache = data.map((e) => BannerModel.fromJson(e)).toList();

      return _cache!;
    }

    return [];
  }
}
