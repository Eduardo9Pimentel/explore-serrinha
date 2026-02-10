import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../widgets/cached_image.dart'; // Importe seu widget de imagem cacheada
import 'details_page.dart';

class ListPage extends StatefulWidget {
  final String title;
  final Color themeColor;
  final String categoryFilter; // O nome exato da categoria no banco de dados (ex: 'restaurante')

  const ListPage({
    super.key,
    required this.title,
    required this.themeColor,
    required this.categoryFilter,
  });

  @override
  State<ListPage> createState() => _ListPageState();
}

class _ListPageState extends State<ListPage> {
  final _supabase = Supabase.instance.client;
  List<Map<String, dynamic>> _locais = [];
  bool _isLoading = true;
  String _searchText = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    try {
      final response = await _supabase
          .from('estabelecimentos')
          .select()
          .eq('categoria', widget.categoryFilter)
          .eq('ativo_parceiro', true) // Só mostra os ativos
          .order('nome', ascending: true);

      if (mounted) {
        setState(() {
          _locais = List<Map<String, dynamic>>.from(response);
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Erro ao buscar dados: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<Map<String, dynamic>> get _filteredLocais {
    if (_searchText.isEmpty) {
      return _locais;
    }
    return _locais.where((local) {
      final nome = local['nome'].toString().toLowerCase();
      return nome.contains(_searchText.toLowerCase());
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final filteredList = _filteredLocais;

    return Scaffold(
      // Fundo um pouco mais claro para destacar os cards
      backgroundColor: const Color(0xFFF5F7F5),
      body: CustomScrollView(
        slivers: [
          // 1. Cabeçalho Elegante com Busca
          SliverAppBar(
            backgroundColor: widget.themeColor,
            expandedHeight: 140.0, // Altura menor para ficar mais compacto
            floating: false,
            pinned: true,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            flexibleSpace: FlexibleSpaceBar(
              titlePadding: const EdgeInsets.only(left: 20, bottom: 70),
              title: Text(
                widget.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800, // Fonte mais grossa
                  fontSize: 22, // Um pouco menor
                ),
              ),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                    colors: [widget.themeColor, widget.themeColor.withOpacity(0.7)],
                  ),
                ),
              ),
            ),
            // Barra de busca acoplada no AppBar
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(60),
              child: Container(
                height: 60,
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 15),
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _searchText = value),
                  decoration: InputDecoration(
                    hintText: 'Buscar em ${widget.title}...',
                    hintStyle: TextStyle(color: Colors.grey[400]),
                    prefixIcon: const Icon(Icons.search, color: Colors.grey),
                    suffixIcon: _searchText.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, color: Colors.grey),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchText = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: EdgeInsets.zero,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide.none,
                    ),// Sombra leve
                  ),
                ),
              ),
            ),
          ),

          // 2. Conteúdo (Lista de Cards)
          _isLoading
              ? const SliverFillRemaining(child: Center(child: CircularProgressIndicator()))
              : filteredList.isEmpty
                  ? SliverFillRemaining(
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.search_off, size: 60, color: Colors.grey[300]),
                            const SizedBox(height: 20),
                            Text("Nenhum local encontrado.", style: TextStyle(color: Colors.grey[600])),
                          ],
                        ),
                      ),
                    )
                  : SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          return _buildLocalCard(filteredList[index]);
                        },
                        childCount: filteredList.length,
                      ),
                    ),
           // Espaço extra no final para não ficar colado
           const SliverToBoxAdapter(child: SizedBox(height: 30)),
        ],
      ),
    );
  }

  Widget _buildLocalCard(Map<String, dynamic> local) {
    // DESIGN PROFISSIONAL: Card mais baixo e largo
    return GestureDetector(
      onTap: () {
        Navigator.push(context, MaterialPageRoute(builder: (_) => DetailsPage(local: local)));
      },
      child: Container(
        // Margem lateral para não colar na tela e margem inferior menor para aproximar os itens
        margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12), // Bordas menos arredondadas (mais moderno)
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08), // Sombra mais suave
              blurRadius: 15,
              offset: const Offset(0, 5),
            )
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: AspectRatio(
            aspectRatio: 2.3 / 1, // <--- O SEGREDO: Formato panorâmico (mais baixo)
            child: Stack(
              children: [
                // 1. Imagem de Fundo
                CachedImage(
                  imageUrl: local['foto_url'],
                  fit: BoxFit.cover,
                  width: double.infinity,
                ),

                // 2. Degradê para o texto (Ajustado para o novo formato)
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        Colors.black.withOpacity(0.8)
                      ],
                      stops: const [0.3, 1.0], // Começa o preto mais cedo
                    ),
                  ),
                ),

                // 3. Textos
                Positioned(
                  bottom: 15,
                  left: 15,
                  right: 15,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Categoria (Chip pequeno)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: widget.themeColor,
                          borderRadius: BorderRadius.circular(6), // Mais quadrado
                        ),
                        child: Text(
                          (local['categoria'] ?? '').toString().toUpperCase(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Título
                      Text(
                        local['nome'] ?? 'Sem nome',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          height: 1.1
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      // Localização curta (opcional, se tiver espaço)
                      if (local['localizacao_curta'] != null) ...[
                         const SizedBox(height: 4),
                         Row(
                           children: [
                             const Icon(Icons.location_on, color: Colors.white70, size: 14),
                             const SizedBox(width: 4),
                             Expanded(
                               child: Text(
                                 local['localizacao_curta'],
                                 style: const TextStyle(color: Colors.white70, fontSize: 12),
                                 maxLines: 1, overflow: TextOverflow.ellipsis
                               ),
                             ),
                           ],
                         )
                      ]
                    ],
                  ),
                ),
                
                // --- AVALIAÇÃO (ESTRELAS) REMOVIDA DAQUI ---
              ],
            ),
          ),
        ),
      ),
    );
  }
}