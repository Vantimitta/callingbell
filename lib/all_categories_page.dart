import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'main.dart';
import 'models/category_model.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class AllCategoriesPage extends StatefulWidget {
  const AllCategoriesPage({super.key});

  @override
  State<AllCategoriesPage> createState() => _AllCategoriesPageState();
}

class _AllCategoriesPageState extends State<AllCategoriesPage> {
  List<CategoryModel> categories = [];
  final TextEditingController controller = TextEditingController();
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final response = await http.get(
        Uri.parse(
          "https://negocioapi-awh0gkb4gugdgbcb.southindia-01.azurewebsites.net/negocio/getCategories?showuiorder=1",
        ),
      );

      if (response.statusCode == 200) {
        final List data = jsonDecode(response.body);

        categories = data.map((e) => CategoryModel.fromJson(e)).toList();

        if (mounted) {
          setState(() {});
        }
      }
    } catch (e) {
      debugPrint("CATEGORY ERROR: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      bottomNavigationBar: const BottomNavBar(),
      // ✅ TOPBAR
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(70),
        child: SafeArea(
          child: Material(
            color: Colors.white,
            elevation: 0,
            child: const TopBar(),
          ),
        ),
      ),

      body: Column(
        children: [
          // ✅ SEARCH BOX
          const AnimatedSearchBox(),

          // ✅ CATEGORY LIST
          Expanded(
            child: categories.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : ListView.separated(
                    padding: const EdgeInsets.all(12),
                    itemCount: categories.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final item = categories[i];

                      return Material(
                        elevation: 1,
                        borderRadius: BorderRadius.circular(16),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          leading: Container(
                            height: 50,
                            width: 50,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: Colors.purple.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: (item.imageurl.toString().trim().isNotEmpty)
                                ? SvgPicture.network(
                                    item.imageurl,
                                    fit: BoxFit.contain,
                                  )
                                : const Icon(
                                    Icons.category,
                                    size: 26,
                                    color: Colors.grey,
                                  ),
                          ),
                          title: Text(
                            item.name,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          trailing: const Icon(
                            Icons.arrow_forward_ios,
                            size: 16,
                          ),
                          onTap: () {
                            ScaffoldMessenger.of(
                              context,
                            ).showSnackBar(SnackBar(content: Text(item.name)));
                          },
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
