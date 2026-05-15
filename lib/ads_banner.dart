import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class AdsBannerWidget extends StatefulWidget {
  const AdsBannerWidget({super.key});

  @override
  State<AdsBannerWidget> createState() => _AdsBannerWidgetState();
}

class _AdsBannerWidgetState extends State<AdsBannerWidget> {
  List<String> adImages = [];

  final PageController _pageController = PageController();

  int currentPage = 0;

  Timer? timer;

  @override
  void initState() {
    super.initState();
    loadAds();
  }

  Future<void> loadAds() async {
    try {
      final response = await http.get(
        Uri.parse(
          'https://negocioapi-awh0gkb4gugdgbcb.southindia-01.azurewebsites.net/negocio/getads',
        ),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);

        adImages = data.map((e) => e.toString()).toList();

        setState(() {});

        // Start auto slider only if data exists
        if (adImages.isNotEmpty) {
          startSlider();
        }
      }
    } catch (e) {
      debugPrint(e.toString());
    }
  }

  void startSlider() {
    timer?.cancel();

    timer = Timer.periodic(const Duration(seconds: 3), (Timer timer) {
      if (!_pageController.hasClients) return;

      currentPage++;

      if (currentPage >= adImages.length) {
        currentPage = 0;
      }

      _pageController.animateToPage(
        currentPage,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Hide widget if no banners
    if (adImages.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      children: [
        SizedBox(
          height: 180,
          child: PageView.builder(
            controller: _pageController,
            itemCount: adImages.length,
            onPageChanged: (index) {
              currentPage = index;
            },
            itemBuilder: (context, index) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    adImages[index],
                    fit: BoxFit.cover,
                    width: double.infinity,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        color: Colors.grey.shade300,
                        child: const Center(
                          child: Icon(Icons.broken_image),
                        ),
                      );
                    },
                  ),
                ),
              );
            },
          ),
        ),

        const SizedBox(height: 10),

        // Dots Indicator
        // Row(
        //   mainAxisAlignment: MainAxisAlignment.center,
        //   children: List.generate(
        //     adImages.length,
        //     (index) => Container(
        //       margin: const EdgeInsets.symmetric(horizontal: 4),
        //       width: currentPage == index ? 12 : 8,
        //       height: currentPage == index ? 12 : 8,
        //       decoration: BoxDecoration(
        //         color: currentPage == index ? Colors.blue : Colors.grey,
        //         shape: BoxShape.circle,
        //       ),
        //     ),
        //   ),
        // ),
      ],
    );
  }
}
