import 'dart:async'; // Para o Timer (Debounce)
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'details_page.dart';
import 'event_details_page.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final TextEditingController _searchController = TextEditingController();
  final SupabaseClient _supabase = Supabase.instance.client;
  
  // Controle de Estado
  List<Map<String, dynamic>> _resultados = [];
  bool _isLoading = false;
  String _filtroSelecionado = 'Todos';
  Timer? _debounce; // O segredo da performance

  // Opções de filtro (O que aparece na tela vs O que busca no banco)
  final Map<String, String?> _categoriasMap = {
    'Todos': null,
    'Eventos': 'evento',
    'Restaurantes': 'restaurante',
    'Hospedagem': 'hospedagem',
    'Trilhas': 'trilha',
    'Comércio': 'comercio',
    'Serviços': 'servicos',
  };

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  // --- O CÉREBRO DA BUSCA 🧠 ---
  Future<void> _realizarBusca(String query) async {
    if (query.trim().isEmpty) {
      setState(() {
        _resultados = [];
        _isLoading = false;
      });
      return;
    }

    setState(() => _isLoading = true);

    List<Map<String, dynamic>> listaFinal = [];
    final textoBusca = "%$query%"; 

    try {
      // 1. BUSCA EVENTOS
      if (_filtroSelecionado == 'Todos' || _filtroSelecionado == 'Eventos') {
        final dataAgora = DateTime.now().toIso8601String();
        
        // CORREÇÃO: Monta a string do OR corretamente
        final filtroOr = 'titulo.ilike.$textoBusca,descricao.ilike.$textoBusca';

        final eventos = await _supabase
            .from('eventos')
            .select('*, estabelecimentos(*)')
            .eq('status', 'aprovado')
            .gte('data_evento', dataAgora)
            .or(filtroOr); // <--- Assim funciona melhor

        for (var e in eventos) {
          final map = Map<String, dynamic>.from(e);
          map['tipo_resultado'] = 'evento';
          listaFinal.add(map);
        }
      }

      // 2. BUSCA LUGARES
      if (_filtroSelecionado != 'Eventos') {
        // CORREÇÃO: Monta a string do OR corretamente
        final filtroOrLugar = 'nome.ilike.$textoBusca,descricao.ilike.$textoBusca';

        var queryBuilder = _supabase
            .from('estabelecimentos')
            .select()
            .eq('ativo_parceiro', true)
            .or(filtroOrLugar); // <--- Assim funciona melhor

        // Filtro de Categoria
        final catBanco = _categoriasMap[_filtroSelecionado];
        if (catBanco != null && _filtroSelecionado != 'Todos') {
          queryBuilder = queryBuilder.eq('categoria', catBanco);
        }

        final lugares = await queryBuilder;

        for (var l in lugares) {
          final map = Map<String, dynamic>.from(l);
          map['tipo_resultado'] = 'lugar'; // Diferencia quem é quem
          listaFinal.add(map);
        }
      }

      setState(() {
        _resultados = listaFinal;
        _isLoading = false;
      });

    } catch (e) {
      debugPrint("Erro na busca: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- GATILHO DA DIGITAÇÃO (DEBOUNCE) ---
  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    
    // Espera 500ms. Se o usuário parou de digitar, aí sim busca.
    _debounce = Timer(const Duration(milliseconds: 500), () {
      _realizarBusca(query);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FBF8),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: TextField(
          controller: _searchController,
          autofocus: true, // Já abre com teclado
          onChanged: _onSearchChanged,
          decoration: const InputDecoration(
            hintText: "Buscar eventos, locais...",
            border: InputBorder.none,
            hintStyle: TextStyle(color: Colors.grey),
          ),
          style: const TextStyle(color: Colors.black, fontSize: 18),
        ),
        actions: [
          if (_searchController.text.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.close, color: Colors.grey),
              onPressed: () {
                _searchController.clear();
                _realizarBusca('');
              },
            )
        ],
      ),
      body: Column(
        children: [
          // --- FILTROS HORIZONTAIS ---
          Container(
            height: 60,
            padding: const EdgeInsets.symmetric(vertical: 10),
            color: Colors.white,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: _categoriasMap.keys.map((filtro) {
                final isSelected = _filtroSelecionado == filtro;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(filtro),
                    selected: isSelected,
                    selectedColor: const Color(0xFF2D5A27),
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : const Color(0xFF2D5A27),
                      fontWeight: FontWeight.bold,
                    ),
                    backgroundColor: Colors.grey[100],
                    onSelected: (bool selected) {
                      if (selected) {
                        setState(() => _filtroSelecionado = filtro);
                        _realizarBusca(_searchController.text); // Refaz a busca com o novo filtro
                      }
                    },
                  ),
                );
              }).toList(),
            ),
          ),
          
          const Divider(height: 1),

          // --- LISTA DE RESULTADOS ---
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF2D5A27)))
                : _resultados.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.search_off, size: 60, color: Colors.grey[300]),
                            const SizedBox(height: 10),
                            Text(
                              _searchController.text.isEmpty ? "Digite para buscar" : "Nenhum resultado encontrado",
                              style: TextStyle(color: Colors.grey[500], fontSize: 16),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _resultados.length,
                        itemBuilder: (context, index) {
                          final item = _resultados[index];
                          final bool ehEvento = item['tipo_resultado'] == 'evento';
                          
                          return _buildResultCard(item, ehEvento);
                        },
                      ),
          ),
        ],
      ),
    );
  }

  // --- CARD DE RESULTADO (GENÉRICO) ---
  Widget _buildResultCard(Map<String, dynamic> item, bool ehEvento) {
    String titulo = ehEvento ? (item['titulo'] ?? '') : (item['nome'] ?? '');
    String desc = item['descricao'] ?? '';
    String? imgUrl = item['foto_url'];
    
    // Ícone muda dependendo do tipo
    IconData iconeTipo;
    Color corTipo;
    String textoTipo;

    if (ehEvento) {
      iconeTipo = Icons.calendar_month;
      corTipo = Colors.orange;
      textoTipo = "EVENTO";
    } else {
      // Tenta adivinhar o ícone pela categoria do lugar
      final cat = (item['categoria'] ?? '').toString().toLowerCase();
      
      if (cat == 'restaurante') { 
        iconeTipo = Icons.restaurant; 
        corTipo = Colors.redAccent; 
        textoTipo = "GASTRONOMIA"; 
      }
      else if (cat == 'hospedagem') { 
        iconeTipo = Icons.bed; 
        corTipo = Colors.blue; 
        textoTipo = "HOSPEDAGEM"; 
      }
      else if (cat == 'trilha') { 
        iconeTipo = Icons.landscape; 
        corTipo = Colors.green; 
        textoTipo = "AVENTURA"; 
      }
      else if (cat == 'comercio') {
        iconeTipo = Icons.store;
        corTipo = Colors.purple;
        textoTipo = "COMÉRCIO";
      }
      // 👇 AQUI ESTÁ A CORREÇÃO:
      else if (cat == 'servicos' || cat == 'servico') { 
        iconeTipo = Icons.handyman; // Ícone de ferramenta
        corTipo = const Color(0xFF2D5A27); // Verde do app ou outro destaque
        textoTipo = "SERVIÇO"; 
      }
      else { 
        iconeTipo = Icons.place; 
        corTipo = Colors.grey; 
        textoTipo = "OUTRO"; 
      }
    }

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding: const EdgeInsets.all(10),
        onTap: () {
          // NAVEGAÇÃO INTELIGENTE 🧭
          if (ehEvento) {
            Navigator.push(context, MaterialPageRoute(builder: (_) => EventDetailsPage(evento: item)));
          } else {
            // Se for lugar, precisamos montar o objeto 'local' que a DetailsPage espera
            // A DetailsPage espera um Map com as infos. Como já temos, passamos direto.
            Navigator.push(context, MaterialPageRoute(builder: (_) => DetailsPage(local: item)));
          }
        },
        leading: Container(
          width: 60, height: 60,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            color: Colors.grey[200],
            image: (imgUrl != null && imgUrl.isNotEmpty) 
              ? DecorationImage(image: NetworkImage(imgUrl), fit: BoxFit.cover) 
              : null,
          ),
          child: (imgUrl == null || imgUrl.isEmpty) ? Icon(iconeTipo, color: Colors.grey) : null,
        ),
        title: Text(titulo, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(iconeTipo, size: 12, color: corTipo),
                const SizedBox(width: 4),
                Text(textoTipo, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: corTipo)),
              ],
            ),
            const SizedBox(height: 2),
            Text(desc, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
          ],
        ),
        trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
      ),
    );
  }
}