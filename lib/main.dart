import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

void main() => runApp(BinderApp());

class BinderApp extends StatefulWidget {
  @override
  _BinderAppState createState() => _BinderAppState();
}

class _BinderAppState extends State<BinderApp> {
  final PageController _controller = PageController();
  late Future<List<String>> _cardUrls;

  @override
  void initState() {
    super.initState();
    _cardUrls = fetchCardImages();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Virtual Binder",
      theme: ThemeData.dark(),
      home: Scaffold(
        appBar: AppBar(title: const Text("Virtual Binder")),
        body: FutureBuilder<List<String>>(
          future: _cardUrls,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            } else if (snapshot.hasError) {
              return Center(child: Text('Error: ${snapshot.error}'));
            } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const Center(child: Text('No cards available.'));
            } else {
              final cardUrls = snapshot.data!;
              final totalCards = cardUrls.length;
              final cardsPerPage = 9;
              final totalPages = (totalCards / cardsPerPage).ceil();

              return Column(
                children: [
                  Expanded(
                    child: PageView.builder(
                      controller: _controller,
                      itemCount: totalPages,
                      itemBuilder: (context, pageIndex) {
                        return BinderPage(
                          pageNumber: pageIndex + 1,
                          cardsPerPage: cardsPerPage,
                          totalCards: totalCards,
                          cardUrls: cardUrls,
                        );
                      },
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: SmoothPageIndicator(
                      controller: _controller,
                      count: totalPages,
                      effect: WormEffect(
                        activeDotColor: Colors.amber,
                        dotHeight: 12,
                        dotWidth: 12,
                      ),
                    ),
                  ),
                ],
              );
            }
          },
        ),
      ),
    );
  }

  // Fetch cards from TCGdex API
  Future<List<String>> fetchCardImages() async {
    final url = Uri.parse('https://api.tcgdex.net/v1/cards?limit=36'); // adjust limit
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      // Extract image URLs from API response
      List<String> images = [];
      for (var card in data['data']) {
        if (card['images'] != null && card['images']['normal'] != null) {
          images.add(card['images']['normal']);
        }
      }
      return images;
    } else {
      throw Exception('Failed to load cards: ${response.statusCode}');
    }
  }
}

class BinderPage extends StatelessWidget {
  final int pageNumber;
  final int cardsPerPage;
  final int totalCards;
  final List<String> cardUrls;

  const BinderPage({
    required this.pageNumber,
    required this.cardsPerPage,
    required this.totalCards,
    required this.cardUrls,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    int startIndex = (pageNumber - 1) * cardsPerPage;
    int remainingCards = totalCards - startIndex;
    int cardsOnThisPage = remainingCards >= cardsPerPage ? cardsPerPage : remainingCards;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: GridView.builder(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
        ),
        itemCount: cardsOnThisPage,
        itemBuilder: (context, index) {
          int cardNumber = startIndex + index;
          String imageUrl = cardUrls[cardNumber];

          return GestureDetector(
            onTap: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text("Tapped card ${cardNumber + 1} on page $pageNumber")),
              );
            },
            child: CardSlot(imageUrl: imageUrl),
          );
        },
      ),
    );
  }
}

class CardSlot extends StatelessWidget {
  final String imageUrl;
  const CardSlot({required this.imageUrl, super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.blueGrey[900],
        border: Border.all(color: Colors.white30, width: 2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: CachedNetworkImage(
          imageUrl: imageUrl,
          fit: BoxFit.cover,
          placeholder: (context, url) => const Center(child: CircularProgressIndicator()),
          errorWidget: (context, url, error) => const Icon(Icons.error),
        ),
      ),
    );
  }
}
