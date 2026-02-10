import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart'; // <--- Importante
import 'details_page.dart'; // <--- Para navegar

class MapPage extends StatefulWidget {
  const MapPage({super.key});

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  final MapController _mapController = MapController();
  final SupabaseClient _supabase = Supabase.instance.client;
  
  // 📍 CENTRO DA SERRINHA (Ponto de partida)
  final LatLng _centroSerrinha = const LatLng(-22.3807, -44.4927); 
  
  LatLng? _minhaPosicao;
  List<Marker> _marcadores = []; // Lista dinâmica de pinos
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _iniciarMapa();
  }

  Future<void> _iniciarMapa() async {
    await Future.wait([
      _buscarLocalizacaoUsuario(),
      _buscarLocaisNoSupabase(), // <--- Busca os dados reais
    ]);
  }

  // --- 1. BUSCA DADOS DO SUPABASE ---
  Future<void> _buscarLocaisNoSupabase() async {
    try {
      // Busca apenas parceiros ativos
      final data = await _supabase
          .from('estabelecimentos')
          .select()
          .eq('ativo_parceiro', true);

      final List<Marker> novosMarcadores = [];

      for (var local in data) {
        // Verifica se tem latitude e longitude cadastradas
        if (local['latitude'] != null && local['longitude'] != null) {
          final double lat = double.parse(local['latitude'].toString());
          final double long = double.parse(local['longitude'].toString());
          
          novosMarcadores.add(
            _criarPinoDinamico(
              lat: lat,
              long: long,
              local: local, // Passamos o objeto inteiro pra poder abrir os detalhes depois
            ),
          );
        }
      }

      if (mounted) {
        setState(() {
          _marcadores = novosMarcadores;
        });
      }
    } catch (e) {
      debugPrint("Erro ao buscar locais no mapa: $e");
    }
  }

  // --- 2. BUSCA GPS DO USUÁRIO ---
  Future<void> _buscarLocalizacaoUsuario() async {
    bool servicoAtivo;
    LocationPermission permissao;

    servicoAtivo = await Geolocator.isLocationServiceEnabled();
    if (!servicoAtivo) {
      setState(() => _isLoading = false);
      return;
    }

    permissao = await Geolocator.checkPermission();
    if (permissao == LocationPermission.denied) {
      permissao = await Geolocator.requestPermission();
      if (permissao == LocationPermission.denied) {
        setState(() => _isLoading = false);
        return;
      }
    }

    if (permissao == LocationPermission.deniedForever) {
      setState(() => _isLoading = false);
      return;
    }

    try {
      Position posicao = await Geolocator.getCurrentPosition();
      if (mounted) {
        setState(() {
          _minhaPosicao = LatLng(posicao.latitude, posicao.longitude);
          _isLoading = false;
        });
        // Opcional: Centralizar no usuário ao abrir
        // _mapController.move(_minhaPosicao!, 15.0);
      }
    } catch (e) {
      debugPrint("Erro ao pegar GPS: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Explorar Mapa 🗺️", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF2D5A27),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.location_city),
            onPressed: () => _mapController.move(_centroSerrinha, 14.0),
          ),
          if (_minhaPosicao != null)
            IconButton(
              icon: const Icon(Icons.my_location),
              onPressed: () => _mapController.move(_minhaPosicao!, 16.0),
            ),
        ],
      ),
      body: FlutterMap(
        mapController: _mapController,
        options: MapOptions(
          initialCenter: _centroSerrinha,
          initialZoom: 14.5,
          minZoom: 5.0,
          maxZoom: 18.0,
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.explore.serrinha',
          ),

          // CAMADA DE MARCADORES
          MarkerLayer(
            markers: [
              // Pino do Usuário (se tiver GPS)
              if (_minhaPosicao != null)
                Marker(
                  point: _minhaPosicao!,
                  width: 60,
                  height: 60,
                  child: const Column(
                    children: [
                      Icon(Icons.person_pin_circle, color: Colors.blueAccent, size: 40),
                      Icon(Icons.circle, color: Colors.blueAccent, size: 10),
                    ],
                  ),
                ),
              
              // Pinos dos Locais (vindos do Banco)
              ..._marcadores,
            ],
          ),
          
          const RichAttributionWidget(
            attributions: [TextSourceAttribution('OpenStreetMap contributors')],
          ),
        ],
      ),
    );
  }

  // --- CRIADOR DE PINO INTELIGENTE ---
  Marker _criarPinoDinamico({
    required double lat, 
    required double long, 
    required Map<String, dynamic> local, // Recebe os dados do banco
  }) {
    // Define ícone e cor baseado na categoria
    IconData icone;
    Color cor;
    String cat = (local['categoria'] ?? '').toString().toLowerCase();

    if (cat == 'restaurante') {
      icone = Icons.restaurant;
      cor = Colors.red;
    } else if (cat == 'hospedagem') {
      icone = Icons.bed;
      cor = Colors.blue;
    } else if (cat == 'trilha') {
      icone = Icons.landscape;
      cor = Colors.green;
    } else if (cat == 'servicos') {
      icone = Icons.handyman;
      cor = Colors.purple;
    } else {
      icone = Icons.place;
      cor = Colors.orange;
    }

    return Marker(
      point: LatLng(lat, long),
      width: 50,
      height: 50,
      child: GestureDetector(
        onTap: () {
          _mostrarDetalhesBottom(local, icone, cor);
        },
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 4)],
            border: Border.all(color: cor, width: 2),
          ),
          child: Icon(icone, color: cor, size: 28),
        ),
      ),
    );
  }

  // --- O MODAL QUE ABRE AO CLICAR ---
  void _mostrarDetalhesBottom(Map<String, dynamic> local, IconData icon, Color color) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        height: 220, // Altura do modal
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Linha de Título
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
                  child: Icon(icon, color: color, size: 30),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        local['nome'] ?? 'Sem nome', 
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        local['categoria']?.toString().toUpperCase() ?? '',
                        style: TextStyle(color: Colors.grey[600], fontSize: 12),
                      ),
                    ],
                  ),
                ),
                // Nota
                if (local['nota'] != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: Colors.amber, borderRadius: BorderRadius.circular(8)),
                  child: Text("⭐ ${local['nota']}", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                )
              ],
            ),
            
            const SizedBox(height: 15),
            
            // Descrição curta
            Text(
              local['descricao'] ?? "Clique em ver detalhes para saber mais.",
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: Colors.grey[600]),
            ),

            const Spacer(),

            // BOTÃO DE AÇÃO
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2D5A27),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: () {
                  Navigator.pop(context); // Fecha o modal
                  // Navega para a página oficial do local
                  Navigator.push(context, MaterialPageRoute(builder: (_) => DetailsPage(local: local)));
                },
                child: const Text("VER PÁGINA COMPLETA", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            )
          ],
        ),
      ),
    );
  }
}