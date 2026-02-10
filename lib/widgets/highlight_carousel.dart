import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../screens/details_page.dart';
import 'cached_image.dart';

class HighlightCarousel extends StatefulWidget {
  const HighlightCarousel({super.key});

  @override
  State<HighlightCarousel> createState() => _HighlightCarouselState();
}

class _HighlightCarouselState extends State<HighlightCarousel> {
  final _supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _destaques = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _buscarDestaques();
  }

  Future<void> _buscarDestaques() async {
    try {
      // 1. Busca APENAS pelo status (mais simples, menos chance de erro)
      final data = await _supabase
          .from('estabelecimentos')
          .select()
          .eq('ativo_parceiro', true)
          .eq('is_destaque', true)
          .limit(10); // Traz até 10 pra gente filtrar depois

      // 2. Filtra no Dart (Segurança extra contra fotos vazias ou nulas)
      final listaFiltrada = List<Map<String, dynamic>>.from(data).where((item) {
        final foto = item['foto_url'];
        // Só aceita se não for nulo E não for texto vazio
        return foto != null && foto.toString().trim().isNotEmpty;
      }).toList();

      if (mounted) {
        setState(() {
          _destaques = listaFiltrada;
          _isLoading = false;
        });
        
        // Debug no Console (Pra você ver se achou algo)
        print("🔍 DESTAQUES ENCONTRADOS: ${_destaques.length}");
      }
    } catch (e) {
      debugPrint("Erro destaques: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Se estiver carregando, mostra um espaço vazio (loading skeleton ficaria melhor, mas ok)
    if (_isLoading) return const SizedBox(height: 160); 
    
    // Se a lista estiver vazia, esconde o componente (retorna tamanho zero)
    if (_destaques.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Título Bonitinho
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
          child: Row(
            children: const [
              Icon(Icons.local_fire_department, color: Colors.orange, size: 20),
              SizedBox(width: 8),
              Text("Destaques da Semana", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1B3318))),
            ],
          ),
        ),
        
        // O Carrossel
        CarouselSlider(
          options: CarouselOptions(
            height: 160.0,
            autoPlay: true,
            autoPlayInterval: const Duration(seconds: 5),
            enlargeCenterPage: true,
            aspectRatio: 2.0,
            viewportFraction: 0.85,
          ),
          items: _destaques.map((local) {
            return Builder(
              builder: (BuildContext context) {
                return GestureDetector(
                  onTap: () {
                    Navigator.push(context, MaterialPageRoute(builder: (_) => DetailsPage(local: local)));
                  },
                  child: Container(
                    width: MediaQuery.of(context).size.width,
                    margin: const EdgeInsets.symmetric(horizontal: 5.0),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(15),
                      boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 8, offset: const Offset(0, 4))],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(15),
                      child: Stack(
                        children: [
                          // FOTO
                          Positioned.fill(
                            child: CachedImage(
                              imageUrl: local['foto_url'],
                              fit: BoxFit.cover,
                            ),
                          ),
                          
                          // DEGRADÊ
                          Positioned.fill(
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [Colors.transparent, Colors.black.withOpacity(0.8)],
                                  stops: const [0.5, 1.0],
                                ),
                              ),
                            ),
                          ),

                          // TEXTO
                          Positioned(
                            bottom: 15,
                            left: 15,
                            right: 15,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(color: const Color(0xFF2D5A27), borderRadius: BorderRadius.circular(8)),
                                  child: Text(
                                    (local['categoria'] ?? 'Local').toString().toUpperCase(),
                                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  local['nome'] ?? '',
                                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          }).toList(),
        ),
      ],
    );
  }
}