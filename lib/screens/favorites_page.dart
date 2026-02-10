import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'details_page.dart'; 
import '../widgets/skeleton_card.dart';

class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  final _supabase = Supabase.instance.client;
  
  List<dynamic> _favoritos = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _carregarFavoritos();
  }

  // --- BUSCA OS DADOS (VERSÃO BLINDADA) ---
  Future<void> _carregarFavoritos() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> savedIds = prefs.getStringList('favorite_ids') ?? [];

    // Se não tiver nada salvo no celular, nem vai no banco
    if (savedIds.isEmpty) {
      if (mounted) setState(() { _favoritos = []; _isLoading = false; });
      return;
    }

    try {
      // AQUI ESTAVA O ERRO: Não convertemos mais para int.
      // O Supabase entende a lista de Strings e acha os IDs correspondentes.
      final response = await _supabase
          .from('estabelecimentos')
          .select()
          .filter('id', 'in', savedIds); // <--- MÁGICA AQUI

      if (mounted) {
        setState(() {
          _favoritos = response;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Erro ao buscar favoritos: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FBF8),
      appBar: AppBar(
        title: const Text("Meus Favoritos ❤️", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: const Color(0xFF2D5A27),
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isLoading
    ? ListView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: 4,
        itemBuilder: (context, index) => const SkeletonCard(),
      )
    : _favoritos.isEmpty
              ? _buildEmptyState()
              : ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: _favoritos.length,
                  itemBuilder: (context, index) {
                    final local = _favoritos[index];
                    return _buildFavoriteCard(local);
                  },
                ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.favorite_border, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 15),
          Text("Sua lista está vazia.", style: TextStyle(color: Colors.grey[500], fontSize: 16)),
          const SizedBox(height: 10),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Explorar locais", style: TextStyle(color: Color(0xFF2D5A27), fontWeight: FontWeight.bold)),
          )
        ],
      ),
    );
  }

  Widget _buildFavoriteCard(Map<String, dynamic> local) {
    // Detecta se é serviço para ajustar o subtítulo
    final bool isService = local['categoria'] == 'servicos';
    final String subtitulo = local['localizacao_curta'] ?? (isService ? 'Profissional' : 'Serrinha');

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: InkWell(
        onTap: () async {
          // Vai para detalhes e espera voltar (para atualizar caso desfavorite lá)
          await Navigator.push(context, MaterialPageRoute(builder: (_) => DetailsPage(local: local)));
          _carregarFavoritos(); 
        },
        child: Row(
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.only(topLeft: Radius.circular(16), bottomLeft: Radius.circular(16)),
              child: Image.network(
                local['foto_url'] ?? 'https://placehold.co/100x100',
                width: 100, height: 100, fit: BoxFit.cover,
                errorBuilder: (c, o, s) => Container(width: 100, height: 100, color: Colors.grey[200], child: const Icon(Icons.store)),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(local['nome'] ?? 'Nome', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 4),
                    // Se for serviço, mostra a profissão. Se for local, mostra a nota.
                    if (isService)
                       Row(children: [
                         const Icon(Icons.work, size: 14, color: Color(0xFF2D5A27)),
                         const SizedBox(width: 4),
                         Text(subtitulo, style: TextStyle(fontSize: 12, color: Colors.grey[800])),
                       ])
                    else
                       Row(children: [
                         const Icon(Icons.star, size: 14, color: Colors.amber),
                         Text(" ${local['nota'] ?? '5.0'}", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey[800])),
                       ]),
                  ],
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.grey),
              onPressed: () async {
                final prefs = await SharedPreferences.getInstance();
                final List<String> ids = prefs.getStringList('favorite_ids') ?? [];
                ids.remove(local['id'].toString());
                await prefs.setStringList('favorite_ids', ids);
                
                // Feedback visual rápido
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text("Removido dos favoritos"), 
                  duration: Duration(seconds: 1),
                  backgroundColor: Colors.redAccent,
                ));
                
                _carregarFavoritos(); // Atualiza a lista
              },
            )
          ],
        ),
      ),
    );
  }
}