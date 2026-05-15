import 'dart:async';
import 'package:finalmockup/models/category_names_model.dart';
import 'package:flutter/material.dart';
import 'main.dart';

class SearchPage extends StatefulWidget {
  final List<CategoryNameModel> categories;

  // final String city;
  // final String region;
  // final String zip;
  // final String subLocality;
  // final String locality;
  // final String postalCode;

  const SearchPage({
    super.key,
    required this.categories,
    // required this.city,
    // required this.region,
    // required this.zip,
    // required this.subLocality,
    // required this.locality,
    // required this.postalCode,
  });

  //const SearchPage({super.key, required this.categories});
  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final controller = TextEditingController();

  List<CategoryNameModel> allCategories = [];
  List<CategoryNameModel> suggestions = [];

  Timer? debounce;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    allCategories = await CategoryNameService.fetchCategories();

    allCategories.removeWhere((e) => e.name.contains("more"));
    if (mounted) {
      setState(() {});
    }
  }

  void onSearch(String value) {
    debounce?.cancel();

    debounce = Timer(const Duration(milliseconds: 250), () {
      if (value.isEmpty) {
        setState(() => suggestions = []);
        return;
      }

      final result = allCategories.where((e) {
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,

      // ✅ MAIN.DART TOPBAR
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(72),
        child: SafeArea(
          child: const Material(
            color: Colors.white,
            elevation: 0,
            child: TopBar(),
          ),
        ),
      ),

      body: Column(
        children: [
          // ✅ SEARCH BOX
          // Padding(
          //   padding: const EdgeInsets.only(top: 10),
          //   child: Text(
          //     AppLocation.city,
          //     style: const TextStyle(
          //       fontSize: 18,
          //       fontWeight: FontWeight.bold,
          //     ),
          //   ),
          // ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 2, 12, 10),
            child: TextField(
              controller: controller,
              autofocus: true,
              onChanged: (value) {
                onSearch(value);
                setState(() {});
              },
              decoration: InputDecoration(
                hintText: "Search businesses",
                prefixIcon: const Icon(Icons.search),
                suffixIcon: controller.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          controller.clear();

                          setState(() {
                            suggestions = [];
                          });
                        },
                      )
                    : null,
                filled: true,
                fillColor: Colors.grey.shade100,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Colors.blue, width: 1.3),
                ),
              ),
            ),
          ),

          // ✅ LIST
          Expanded(
            child: ListView.separated(
              //  padding: const EdgeInsets.only(left: 12, right: 12, bottom: 12),
              itemCount: controller.text.isEmpty
                  ? allCategories.length
                  : suggestions.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final item =
                    controller.text.isEmpty ? allCategories[i] : suggestions[i];

                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 0,
                  ),
                  title: Text(
                    item.name,
                  ),
                  onTap: () {
                    controller.text = item.name;

                    setState(() {
                      suggestions = [];
                    });

                    FocusScope.of(context).unfocus();

                    showModalBottomSheet(
                      context: context,
                      backgroundColor: Colors.white,
                      shape: const RoundedRectangleBorder(
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(24),
                        ),
                      ),
                      builder: (context) {
                        return Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Center(
                                child: Container(
                                  height: 5,
                                  width: 50,
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade300,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),
                              const Text(
                                "Selected Category",
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.blue.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Text(
                                  item.name,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 20),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: () {
                                    Navigator.pop(context);
                                  },
                                  child: const Text("Close"),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),

      // ✅ FIXED BOTTOM
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              blurRadius: 10,
              color: Colors.black.withValues(alpha: 0.05),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            const BottomNavBar(currentIndex: 1)
          ],
        ),
      ),
    );
  }
}
