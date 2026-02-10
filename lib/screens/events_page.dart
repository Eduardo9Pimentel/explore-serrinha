import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'details_page.dart'; 
import 'event_details_page.dart';

class EventsPage extends StatelessWidget {
  const EventsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final supabase = Supabase.instance.client;
    
    // 🧹 O FAXINEIRO: Pega a data/hora exata de agora
    final agora = DateTime.now().toIso8601String(); 

    return Scaffold(
      backgroundColor: const Color(0xFFF2F5F2),
      appBar: AppBar(
        title: const Text("O que tá rolando?", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: const Color(0xFF2D5A27),
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: FutureBuilder<List<dynamic>>(
        future: supabase
            .from('eventos')
            .select('*, estabelecimentos!inner(*)')
            .eq('ativo', true)
            .eq('status', 'aprovado')
            .gte('data_evento', agora) // <--- MÁGICA 1: Só eventos futuros (Greater Than or Equal NOW)
            .order('data_evento', ascending: true), // <--- MÁGICA 2: Mostra os mais próximos primeiro
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  "Erro no Banco: ${snapshot.error}", 
                  style: const TextStyle(color: Colors.red),
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: Color(0xFF2D5A27)));
          
          final lista = snapshot.data!;

          if (lista.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.event_busy, size: 60, color: Colors.grey[400]),
                  const SizedBox(height: 10),
                  const Text("Nenhum evento rolando agora.", style: TextStyle(color: Colors.grey, fontSize: 16)),
                  const Text("Volte em breve!", style: TextStyle(color: Colors.grey, fontSize: 12)),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: lista.length,
            itemBuilder: (context, index) {
              final evento = lista[index];
              return _buildEventCard(context, evento);
            },
          );
        },
      ),
    );
  }

  Widget _buildEventCard(BuildContext context, Map<String, dynamic> evento) {
    // Dados básicos
    final dono = evento['estabelecimentos'];
    final bool temDono = dono != null;
    final String nomeLocal = temDono ? (dono['nome'] ?? 'Local Parceiro') : '';
    
    // Verifica se é um prazo (Promoção) ou Evento com hora
    bool ePrazo = evento['e_prazo'] ?? false; 
    
    String dataFormatada = 'Data a definir';
    if (evento['data_evento'] != null) {
      try {
        final data = DateTime.parse(evento['data_evento']);
        final dia = data.day.toString().padLeft(2, '0');
        // Array de meses abreviados
        final mes = ['JAN','FEV','MAR','ABR','MAI','JUN','JUL','AGO','SET','OUT','NOV','DEZ'][data.month - 1];
        
        if (ePrazo) {
          // SE FOR PROMOÇÃO: Mostra "Até 12 FEV"
          dataFormatada = "Até $dia $mes";
        } else {
          // SE FOR EVENTO: Mostra "12 FEV • 20:00"
          final hora = "${data.hour.toString().padLeft(2,'0')}:${data.minute.toString().padLeft(2,'0')}";
          dataFormatada = "$dia $mes • $hora";
        }
      } catch (e) {
        dataFormatada = evento['data_evento'].toString();
      }
    }

    // Lógica das Imagens (Carrossel)
    List<String> imagens = [];
    if (evento['galeria'] != null && (evento['galeria'] as List).isNotEmpty) {
      imagens = List<String>.from(evento['galeria']);
    } else if (evento['foto_url'] != null && evento['foto_url'] != "") {
      imagens = [evento['foto_url']];
    } else if (temDono && dono['foto_url'] != null) {
      imagens = [dono['foto_url']];
    }

    // --- CORES DINÂMICAS ---
    Color corTag = ePrazo ? Colors.orange[900]! : const Color(0xFF2D5A27);
    Color corFundoTag = ePrazo ? Colors.orange[100]! : Colors.white;
    
    if (evento['tipo'] == 'aviso') {
       corTag = Colors.red[900]!;
       corFundoTag = Colors.red[100]!;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 15, offset: const Offset(0, 8))
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EventDetailsPage(evento: evento))),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. ÁREA DA IMAGEM
              Stack(
                children: [
                  SizedBox(
                    height: 200,
                    width: double.infinity,
                    child: imagens.isNotEmpty 
                      ? PageView.builder(
                          itemCount: imagens.length,
                          itemBuilder: (context, index) {
                            return Image.network(imagens[index], fit: BoxFit.cover);
                          },
                        )
                      : Container(color: Colors.grey[200], child: const Icon(Icons.image, color: Colors.grey)),
                  ),

                  // Sombra/Gradiente
                  Positioned(
                    bottom: 0, left: 0, right: 0,
                    child: Container(
                      height: 80,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [Colors.black.withOpacity(0.8), Colors.transparent],
                        ),
                      ),
                    ),
                  ),

                  // TAGS (DATA E LOCAL)
                  Positioned(
                    top: 12, right: 12,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        // Tag de DATA
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: corFundoTag,
                            borderRadius: BorderRadius.circular(20),
                            border: ePrazo ? Border.all(color: corTag, width: 1) : null,
                            boxShadow: [const BoxShadow(color: Colors.black26, blurRadius: 4)],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(ePrazo ? Icons.timer_outlined : Icons.calendar_month, size: 14, color: corTag),
                              const SizedBox(width: 6),
                              Text(dataFormatada, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: corTag)),
                            ],
                          ),
                        ),
                        
                        const SizedBox(height: 6),

                        // Tag de LOCAL
                        if (temDono)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.7),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.location_on, size: 12, color: Colors.white),
                                const SizedBox(width: 4),
                                Text(nomeLocal, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),

                  // Bolinhas do Carrossel
                  if (imagens.length > 1)
                    Positioned(
                      bottom: 10, left: 0, right: 0,
                      child: Center(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(imagens.length, (index) => Container(
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: 6, height: 6,
                            decoration: BoxDecoration(color: Colors.white.withOpacity(0.8), shape: BoxShape.circle),
                          )),
                        ),
                      ),
                    ),
                ],
              ),

              // 2. CONTEÚDO DE TEXTO
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      evento['titulo'] ?? 'Sem título',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, height: 1.1),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      evento['descricao'] ?? '',
                      style: TextStyle(fontSize: 14, color: Colors.grey[600], height: 1.4),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 16),
                    
                    // Botão de Ação
                    if (temDono)
                      Row(
                        children: [
                          Text(
                            ePrazo ? "Pegar Promoção" : "Ver Local", 
                            style: TextStyle(color: corTag, fontWeight: FontWeight.bold)
                          ),
                          const SizedBox(width: 5),
                          Icon(Icons.arrow_forward, size: 16, color: corTag),
                        ],
                      )
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}