import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // Para controlar a cor da barra de status
import 'list_page.dart';
import 'favorites_page.dart';
import 'events_page.dart';
import 'search_page.dart';
import 'advertise_page.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../widgets/cached_image.dart'; 
import 'map_page.dart';
import '../widgets/highlight_carousel.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  
  @override
  void initState() {
    super.initState();
    _setupForegroundMessaging();
  }

  void _setupForegroundMessaging() {
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      if (message.notification != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.notifications_active, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        message.notification!.title ?? 'Novo Aviso',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      Text(message.notification!.body ?? '', style: const TextStyle(fontSize: 14)),
                    ],
                  ),
                ),
              ],
            ),
            backgroundColor: const Color(0xFF2D5A27),
            duration: const Duration(seconds: 6),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.all(16),
            elevation: 4,
          )
        );
      }
    });
  }

  // Função de atualizar (fica dentro da classe _HomePageState, antes do build)
  Future<void> _atualizarTudo() async {
    await Future.delayed(const Duration(seconds: 1));
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);

    return Scaffold(
      // 1. Configurações do Scaffold (Ficam fora do RefreshIndicator)
      backgroundColor: const Color(0xFFF2F5F2),
      
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          // Certifique-se de importar: import 'map_page.dart';
          Navigator.push(context, MaterialPageRoute(builder: (_) => const MapPage()));
        },
        backgroundColor: const Color(0xFF2D5A27),
        icon: const Icon(Icons.map, color: Colors.white),
        label: const Text("Mapa", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),

      // 2. O RefreshIndicator envolve APENAS o corpo rolante
      body: RefreshIndicator(
        onRefresh: _atualizarTudo,
        color: const Color(0xFF2D5A27),
        backgroundColor: Colors.white,
        
        // 3. O Filho é o seu ScrollView original
        child: CustomScrollView(
          slivers: [
            // === CABEÇALHO ===
            SliverAppBar(
              backgroundColor: const Color(0xFF2D5A27),
              expandedHeight: 280.0,
              pinned: true,
              elevation: 0,
              leading: null,
              actions: [
                IconButton(
                  icon: const Icon(Icons.search, color: Colors.white, size: 26),
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SearchPage())),
                ),
                IconButton(
                  icon: const Icon(Icons.favorite_border, color: Colors.white, size: 26),
                  onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FavoritesPage())),
                ),
                
                // Menu de 3 pontinhos
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert, color: Colors.white, size: 26),
                  color: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  onSelected: (value) {
                    if (value == 'anuncie') {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const AdvertisePage()));
                    } else if (value == 'sobre') {
                      showAboutDialog(
                        context: context,
                        applicationName: 'Explore Serrinha',
                        applicationVersion: '1.0.0',
                        applicationIcon: const Icon(Icons.eco, color: Color(0xFF2D5A27), size: 50),
                        children: [const Text("O guia definitivo para o paraíso.")],
                      );
                    }
                  },
                  itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                    const PopupMenuItem<String>(
                      value: 'anuncie',
                      child: Row(
                        children: [
                          Icon(Icons.campaign, color: Color(0xFF2D5A27)),
                          SizedBox(width: 10),
                          Text('Anuncie Conosco', style: TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                    const PopupMenuItem<String>(
                      value: 'sobre',
                      child: Row(
                        children: [
                          Icon(Icons.info_outline, color: Colors.grey),
                          SizedBox(width: 10),
                          Text('Sobre o App'),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 10),
              ],
              flexibleSpace: FlexibleSpaceBar(
                titlePadding: const EdgeInsets.only(left: 20, bottom: 20),
                background: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFF2D5A27), Color(0xFF1B3318)],
                    ),
                  ),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: Opacity(
                          opacity: 0.1,
                          child: Image.network(
                            'https://images.unsplash.com/photo-1441974231531-c6227db76b6e?q=80&w=800',
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      const Positioned(
                        bottom: 80,
                        left: 20,
                        right: 20,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "EXPLORE SERRINHA",
                              style: TextStyle(
                                color: Color(0xFFA5D6A7),
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 2.0,
                              ),
                            ),
                            SizedBox(height: 8),
                            Text(
                              "O que vamos\ncurtir hoje?",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 36,
                                fontWeight: FontWeight.w800,
                                height: 1.1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // === CARROSSEL DE DESTAQUES (NOVO) ===
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: HighlightCarousel(), // <--- Certifique-se de importar isso
              ),
            ),

            // === LISTA DE CATEGORIAS ===
            _buildEssenceList(context),

            const SliverToBoxAdapter(child: SizedBox(height: 80)), // Espaço extra pro botão flutuante não tapar nada
          ],
        ),
      ),
    );
  }

  Widget _buildEssenceList(BuildContext context) {
    final categorias = [
      {'nome': 'Sabor da Serra', 'slug': 'restaurante', 'sub': 'Restaurantes, padarias etc..', 'img': 'https://images.unsplash.com/photo-1504674900247-0877df9cc836?q=80&w=800', 'icon': Icons.restaurant},
      {'nome': 'Hospedagens', 'slug': 'hospedagem', 'sub': 'Relaxe na natureza', 'img': 'https://images.unsplash.com/photo-1566073771259-6a8506099945?q=80&w=800', 'icon': Icons.bed},
      {'nome': 'Trilhas & Cachoeiras', 'slug': 'trilha', 'sub': 'Explore o inexplorado', 'img': 'https://images.unsplash.com/photo-1441974231531-c6227db76b6e?q=80&w=800', 'icon': Icons.landscape},
      {'nome': 'Comércio Local', 'slug': 'comercio', 'sub': 'Mercados e conveniência', 'img': 'https://images.unsplash.com/photo-1534723452862-4c874018d66d?q=80&w=800', 'icon': Icons.storefront},
      {'nome': 'O que está rolando?', 'slug': 'evento', 'sub': 'Eventos, avisos e promoções', 'img': 'https://images.unsplash.com/photo-1492684223066-81342ee5ff30?q=80&w=800', 'icon': Icons.calendar_month},
      
      // 👇 IMAGEM CORRIGIDA AQUI
      {
        'nome': 'Serviços', 
        'slug': 'servicos', 
        'sub': 'Serviços locais', 
        'img': 'https://images.unsplash.com/photo-1475855581690-80accde3ae2b?ixlib=rb-1.2.1&auto=format&fit=crop&w=800&q=80', // Foto de ferramentas NOVA
        'icon': Icons.handyman
      },
    ];

    return SliverList(
      delegate: SliverChildBuilderDelegate(
        (context, index) {
          final cat = categorias[index];
          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 10), 
            height: 180, 
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.15), 
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(24),
                onTap: () {
                  if (cat['slug'] == 'evento') {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => const EventsPage()));
                  } else {
                    // ✅ COMO DEVE FICAR:
                    Navigator.push(context, MaterialPageRoute(builder: (_) => ListPage(
                    title: cat['nome'] as String, // Usa 'nome' em vez de 'titulo'
                    themeColor: const Color(0xFF2D5A27), // Como sua lista não tem cor, use a padrão verde
                    categoryFilter: cat['slug'] as String, // Usa 'slug' em vez de 'id'
                  )));
                  }
                },
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: Stack(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        height: double.infinity,
                        child: CachedImage(
                          imageUrl: cat['img'] as String,
                          fit: BoxFit.cover,
                        ),
                      ),
                      
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withOpacity(0.2),
                              Colors.black.withOpacity(0.9), 
                            ],
                            stops: const [0.4, 0.7, 1.0],
                          ),
                        ),
                      ),

                      Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    cat['nome'] as String,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 24, 
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      Container(
                                        width: 20, 
                                        height: 2, 
                                        color: const Color(0xFF4CAF50), 
                                        margin: const EdgeInsets.only(right: 8),
                                      ),
                                      Text(
                                        cat['sub'] as String,
                                        style: TextStyle(
                                          color: Colors.white.withOpacity(0.9),
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            
                            Container(
                              height: 45,
                              width: 45,
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2), 
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white.withOpacity(0.3), width: 1),
                              ),
                              child: Icon(
                                cat['icon'] as IconData,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
        childCount: categorias.length,
      ),
    );
  }
}