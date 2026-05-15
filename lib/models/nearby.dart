class Nearby {
  List<SubNearbies>? subNearbies;

  Nearby({this.subNearbies});

  Nearby.fromJson(Map<String, dynamic> json) {
    if (json['subNearbies'] != null) {
      subNearbies = <SubNearbies>[];

      json['subNearbies'].forEach((v) {
        subNearbies!.add(SubNearbies.fromJson(v));
      });
    }
  }
}

class SubNearbies {
  String? category;
  String? subTitle;
  String? iconimagepath;
  List<Items>? items;

  SubNearbies({
    this.category,
    this.subTitle,
    this.iconimagepath,
    this.items,
  });

  SubNearbies.fromJson(Map<String, dynamic> json) {
    category = json['category'];
    subTitle = json['subtitle'];
    iconimagepath = json['iconstyle'];
    if (json['items'] != null) {
      items = <Items>[];

      json['items'].forEach((v) {
        items!.add(Items.fromJson(v));
      });
    }
  }
}

class Items {
  String? nearbyName;
  String? imageurl;

  Items({
    this.nearbyName,
    this.imageurl,
  });

  Items.fromJson(Map<String, dynamic> json) {
    nearbyName = json['nearbyName'];
    imageurl = json['imageurl'];
  }
}
