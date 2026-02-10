import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart'; // <--- PACOTE NOVO
import 'dart:ui'; 
import '../widgets/cached_image.dart';

class DetailsPage extends StatefulWidget {
  final Map<String, dynamic> local;

  const DetailsPage({super.key, required this.local});

  @override
  State<DetailsPage> createState() => _DetailsPageState();
}

class _DetailsPageState extends State<DetailsPage> {
  int _currentPage = 0; 
  bool isFavorite = false;

  @override
  void initState() {
    super.initState();
    _checkFavoriteStatus();
  }

  // --- LÓGICA DE FAVORITOS ---
  Future<void> _checkFavoriteStatus() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> favorites = prefs.getStringList('favorite_ids') ?? [];
    final String localId = widget.local['id'].toString();

    if (mounted) {
      setState(() {
        isFavorite = favorites.contains(localId);
      });
    }
  }

  Future<void> _toggleFavorite() async {
    final prefs = await SharedPreferences.getInstance();
    final List<String> favorites = prefs.getStringList('favorite_ids') ?? [];
    final String localId = widget.local['id'].toString();

    setState(() {
      if (isFavorite) {
        favorites.remove(localId);
        isFavorite = false;
        _mostrarFeedback("Removido dos favoritos");
      } else {
        favorites.add(localId);
        isFavorite = true;
        _mostrarFeedback("Salvo nos favoritos ❤️");
      }
    });

    await prefs.setStringList('favorite_ids', favorites);
  }

  // --- LÓGICA DE COMPARTILHAR (NOVA) ---
  void _compartilharLocal() {
    final String nome = widget.local['nome'] ?? 'Local incrível';
    final String categoria = widget.local['categoria'] ?? 'Serrinha';
    
    // Texto bonito para envio
    final String texto = "Olha o que eu achei no Explore Serrinha!\n\n"
        "*$nome* ($categoria)\n"
        "Confira os detalhes no app!";
        
    // Abre o menu nativo do celular (Zap, Insta, Copiar)
    Share.share(texto);
  }

  void _mostrarFeedback(String msg) {
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg), 
        duration: const Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF2D5A27),
      )
    );
  }

  // --- LÓGICA DE CONTATO ---
  Future<void> _abrirWhatsApp() async {
    final phone = widget.local['whatsapp'] ?? '';
    if (phone.toString().isEmpty) {
      _mostrarFeedback('Telefone indisponível');
      return;
    }
    
    final bool isService = widget.local['categoria'] == 'servicos';
    final String textoInicial = isService
        ? "Olá! Vi seu contato no Explore Serrinha e preciso de um orçamento."
        : "Olá! Vi seu local no App da Serrinha e gostaria de mais informações.";

    final message = Uri.encodeComponent(textoInicial);
    final url = Uri.parse("https://wa.me/$phone?text=$message");
    
    try {
      if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
        throw 'Erro';
      }
    } catch (e) {
      _mostrarFeedback('Não foi possível abrir o WhatsApp');
    }
  }

  Future<void> _abrirMapa() async {
    // Tenta pegar latitude e longitude do banco (pode vir como double ou String)
    final double? lat = double.tryParse(widget.local['latitude']?.toString() ?? '');
    final double? long = double.tryParse(widget.local['longitude']?.toString() ?? '');
    
    Uri url;

    if (lat != null && long != null) {
      // 🌟 OPÇÃO 1: GPS PRECISO (Prioridade)
      // Abre o Google Maps direto no pino exato
      url = Uri.parse("https://www.google.com/maps/search/?api=1&query=$lat,$long");
    } else {
      // 🔍 OPÇÃO 2: BUSCA POR TEXTO (Plano B)
      // Se o parceiro não salvou o GPS, tentamos achar pelo nome e endereço
      final String nome = widget.local['nome'] ?? 'Local';
      final String endereco = widget.local['localizacao_curta'] ?? 'Serrinha do Alambari';
      
      // Monta uma busca: "Pizzaria Teste, Estrada Principal, Serrinha do Alambari, Resende - RJ"
      final String query = Uri.encodeComponent("$nome, $endereco, Resende - RJ");
      url = Uri.parse("https://www.google.com/maps/search/?api=1&query=$query");
    }

    try {
      if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
        throw 'Erro ao lançar';
      }
    } catch (e) {
      _mostrarFeedback('Não foi possível abrir o Mapa');
    }
  }

  @override
  Widget build(BuildContext context) {
    // 1. DEFINIÇÕES OBRIGATÓRIAS (Isso corrige os erros de 'variable not defined')
    final local = widget.local; 
    final bool isService = local['categoria'] == 'servicos';
    
    // Define a cor do tema
    Color corTema = const Color(0xFF2D5A27); 
    final cat = (local['categoria'] ?? '').toString().toLowerCase();
    if (cat == 'restaurante') corTema = Colors.orange;
    if (cat == 'hospedagem') corTema = Colors.blue;

    return Scaffold(
      body: Stack(
        children: [
          // 1. CARROSSEL DE IMAGENS
          Positioned(
            top: 0, left: 0, right: 0,
            height: MediaQuery.of(context).size.height * 0.45,
            child: _buildGalleryHeader(local),
          ),

          // 2. BOTÕES DE NAVEGAÇÃO SUPERIOR
          Positioned(
            top: 50, left: 20, right: 20,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildGlassButton(Icons.arrow_back, () => Navigator.pop(context)),
                Row(
                  children: [
                    _buildGlassButton(Icons.share, _compartilharLocal),
                    const SizedBox(width: 10),
                    _buildGlassButton(
                      isFavorite ? Icons.favorite : Icons.favorite_border, 
                      _toggleFavorite,
                      color: isFavorite ? Colors.red : Colors.white
                    ),
                  ],
                ),
              ],
            ),
          ),

          // 3. CONTEÚDO (CARD BRANCO)
          Positioned.fill(
            top: MediaQuery.of(context).size.height * 0.38,
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(topLeft: Radius.circular(35), topRight: Radius.circular(35)),
                boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 20, offset: Offset(0, -5))],
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(25, 30, 25, 90),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)))),
                      const SizedBox(height: 20),

                      // --- TÍTULO E CATEGORIA (Corrigido e sem Nota) ---
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(color: corTema.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                                  child: Text(
                                    (local['categoria'] ?? '').toString().toUpperCase(), 
                                    style: TextStyle(color: corTema, fontWeight: FontWeight.bold, fontSize: 12)
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  local['nome'] ?? 'Sem nome', 
                                  style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, height: 1.1)
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      
                      const SizedBox(height: 10),
                      
                      // Localização
                      Row(children: [
                        Icon(isService ? Icons.work : Icons.location_on, color: const Color(0xFF2D5A27), size: 18), 
                        const SizedBox(width: 5), 
                        Expanded(child: Text(local['localizacao_curta'] ?? (isService ? 'Profissional da região' : 'Serrinha do Alambari'), style: TextStyle(color: Colors.grey[600])))
                      ]),

                      const SizedBox(height: 25), const Divider(), const SizedBox(height: 20),

                      Text(isService ? "Sobre o serviço" : "Sobre o local", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      Text(
                        local['descricao'] ?? 'Sem descrição.', 
                        style: TextStyle(color: Colors.grey[600], fontSize: 16, height: 1.6)
                      ),
                      
                      const SizedBox(height: 20),

                      // Chips de Comodidades
                      if (local['comodidades'] != null && local['comodidades'].toString().trim().isNotEmpty)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text("Destaques", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: (local['comodidades'].toString())
                                  .split(',')
                                  .where((t) => t.trim().isNotEmpty)
                                  .map((tag) {
                                final textoLimpo = tag.trim();
                                return Chip(
                                  label: Text(textoLimpo),
                                  backgroundColor: const Color(0xFF2D5A27).withOpacity(0.1),
                                  labelStyle: const TextStyle(color: Color(0xFF2D5A27), fontWeight: FontWeight.bold, fontSize: 12),
                                  avatar: _getIconForTag(textoLimpo),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 20),
                            const Divider(),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // 4. BARRA INFERIOR (Botões)
          Positioned(
            bottom: 0, left: 0, right: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))],
              ),
              child: isService 
                ? SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _abrirWhatsApp,
                      icon: const Icon(Icons.chat, color: Colors.white, size: 28),
                      label: const Text("CHAMAR NO WHATSAPP", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF25D366),
                        padding: const EdgeInsets.symmetric(vertical: 18),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 2,
                      ),
                    ),
                  )
                : Row(
                  children: [
                    Expanded(
                      flex: 1, 
                      child: OutlinedButton.icon(
                        onPressed: _abrirMapa,
                        icon: const Icon(Icons.map, size: 20),
                        label: const Text("Mapa"),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.black87,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          side: BorderSide(color: Colors.grey[300]!),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton.icon(
                        onPressed: _abrirWhatsApp,
                        icon: const Icon(Icons.chat_bubble_outline, color: Colors.white),
                        label: const Text("Contato", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2D5A27),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          elevation: 0,
                        ),
                      ),
                    ),
                  ],
                ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGlassButton(IconData icon, VoidCallback onTap, {Color color = Colors.white}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.3),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white.withOpacity(0.2)),
        ),
        child: Icon(icon, color: color, size: 24),
      ),
    );
  }

  Widget _buildGalleryHeader(Map<String, dynamic> local) {
    final List<dynamic> galeria = (local['galeria'] is List) ? local['galeria'] : [];
    final String fotoCapa = local['foto_url'] ?? '';
    final List<String> todasFotos = [fotoCapa, ...galeria.map((e) => e.toString())]
        .where((url) => url.isNotEmpty)
        .toList();

    if (todasFotos.isEmpty) {
        return Container(color: Colors.grey[300], child: const Icon(Icons.image_not_supported, color: Colors.grey));
    }

    return Stack(
      children: [
        PageView.builder(
          itemCount: todasFotos.length,
          physics: const BouncingScrollPhysics(),
          onPageChanged: (index) => setState(() => _currentPage = index),
          itemBuilder: (context, index) {
            return CachedImage(
              imageUrl: todasFotos[index],
              width: double.infinity,
              // A altura aqui é controlada pelo pai (o SizedBox lá em cima),
              // então não precisa fixar height, mas o fit cover já é padrão do nosso widget.
            );
          },
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [Colors.black.withOpacity(0.6), Colors.transparent],
                  stops: const [0.0, 0.4],
                ),
              ),
            ),
          ),
        ),
        if (todasFotos.length > 1)
          Positioned(
            // 👇 MUDE AQUI: Subimos de 60 para 110 para sair de trás do card branco
            bottom: 70, 
            left: 0, 
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(todasFotos.length, (index) {
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  height: 6,
                  width: _currentPage == index ? 20 : 6,
                  decoration: BoxDecoration(
                    color: _currentPage == index ? Colors.white : Colors.white54,
                    borderRadius: BorderRadius.circular(3),
                    // Adicione uma sombrinha pra garantir que dê pra ver em fotos claras
                    boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)], 
                  ),
                );
              }),
            ),
          ),
      ],
    );
  }

  Widget? _getIconForTag(String tag) {
    tag = tag.toLowerCase();
    if (tag.contains('wifi')) return const Icon(Icons.wifi, size: 16, color: Color(0xFF2D5A27));
    if (tag.contains('estacionamento')) return const Icon(Icons.local_parking, size: 16, color: Color(0xFF2D5A27));
    if (tag.contains('eletricista') || tag.contains('luz')) return const Icon(Icons.electrical_services, size: 16, color: Color(0xFF2D5A27));
    if (tag.contains('encanador') || tag.contains('água')) return const Icon(Icons.plumbing, size: 16, color: Color(0xFF2D5A27));
    if (tag.contains('guia') || tag.contains('trilha')) return const Icon(Icons.hiking, size: 16, color: Color(0xFF2D5A27));
    if (tag.contains('uber') || tag.contains('motorista') || tag.contains('taxi')) return const Icon(Icons.local_taxi, size: 16, color: Color(0xFF2D5A27));
    if (tag.contains('massagem') || tag.contains('terapia')) return const Icon(Icons.spa, size: 16, color: Color(0xFF2D5A27));
    return null;
  }
}