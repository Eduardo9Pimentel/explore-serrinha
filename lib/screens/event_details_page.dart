import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart'; 
import 'details_page.dart'; // <--- Troque pelo nome real do seu arquivo

class EventDetailsPage extends StatefulWidget {
  final Map<String, dynamic> evento;

  const EventDetailsPage({super.key, required this.evento});

  @override
  State<EventDetailsPage> createState() => _EventDetailsPageState();
}

class _EventDetailsPageState extends State<EventDetailsPage> {
  int _currentImageIndex = 0;

  @override
  Widget build(BuildContext context) {
    final evento = widget.evento;
    final dono = evento['estabelecimentos'];
    final bool temDono = dono != null;

    // --- 1. LÓGICA INTELIGENTE DAS IMAGENS ---
    // (Galeria do Evento > Capa do Evento > Foto do Dono)
    List<String> imagens = [];
    if (evento['galeria'] != null && (evento['galeria'] as List).isNotEmpty) {
      imagens = List<String>.from(evento['galeria']);
    } else if (evento['foto_url'] != null && evento['foto_url'].toString().isNotEmpty) {
      imagens = [evento['foto_url']];
    } else if (temDono && dono['foto_url'] != null) {
      imagens = [dono['foto_url']];
    }

    // --- 2. LÓGICA DE DATA E CORES ---
    bool ePrazo = evento['e_prazo'] ?? false;
    String dataFormatada = 'Data a definir';
    
    if (evento['data_evento'] != null) {
      try {
        final data = DateTime.parse(evento['data_evento']);
        final dia = data.day.toString().padLeft(2, '0');
        final mes = ['JAN','FEV','MAR','ABR','MAI','JUN','JUL','AGO','SET','OUT','NOV','DEZ'][data.month - 1];
        
        if (ePrazo) {
          dataFormatada = "Válido até $dia $mes";
        } else {
          final hora = "${data.hour.toString().padLeft(2,'0')}:${data.minute.toString().padLeft(2,'0')}";
          dataFormatada = "$dia $mes • $hora";
        }
      } catch (e) {
        dataFormatada = evento['data_evento'].toString();
      }
    }

    Color corTema = ePrazo ? Colors.orange[800]! : const Color(0xFF2D5A27);

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- CARROSSEL DE IMAGENS ---
            Stack(
              children: [
                SizedBox(
                  height: 350, 
                  width: double.infinity,
                  child: imagens.isNotEmpty 
                    ? PageView.builder(
                        itemCount: imagens.length,
                        onPageChanged: (index) => setState(() => _currentImageIndex = index),
                        itemBuilder: (context, index) {
                          return Image.network(
                            imagens[index], 
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                color: Colors.grey[200],
                                child: const Center(child: Icon(Icons.broken_image, size: 50, color: Colors.grey)),
                              );
                            },
                          );
                        },
                      )
                    : Container(color: Colors.grey[200], child: const Icon(Icons.image_not_supported, size: 50, color: Colors.grey)),
                ),

                // Botão Voltar
                Positioned(
                  top: 40, left: 16,
                  child: CircleAvatar(
                    backgroundColor: Colors.white,
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.black),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                ),

                // Indicador de Páginas (Bolinhas)
                if (imagens.length > 1)
                  Positioned(
                    bottom: 20, left: 0, right: 0,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(imagens.length, (index) {
                        return Container(
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          width: _currentImageIndex == index ? 10 : 6,
                          height: _currentImageIndex == index ? 10 : 6,
                          decoration: BoxDecoration(
                            color: _currentImageIndex == index ? Colors.white : Colors.white.withOpacity(0.6),
                            shape: BoxShape.circle,
                            boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 4)],
                          ),
                        );
                      }),
                    ),
                  ),
              ],
            ),

            // --- CONTEÚDO ---
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Etiqueta Data
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: corTema.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: corTema),
                    ),
                    child: Text(dataFormatada, style: TextStyle(color: corTema, fontWeight: FontWeight.bold)),
                  ),
                  
                  const SizedBox(height: 15),

                  // Título
                  Text(
                    evento['titulo'] ?? 'Sem título',
                    style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold, height: 1.1),
                  ),
                  
                  const SizedBox(height: 20),

                  // Descrição
                  const Text("SOBRE", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey)),
                  const SizedBox(height: 8),
                  Text(
                    evento['descricao'] ?? 'Sem descrição.',
                    style: const TextStyle(fontSize: 16, height: 1.5, color: Colors.black87),
                  ),

                  const SizedBox(height: 30),
                  const Divider(),
                  const SizedBox(height: 20),

                  // --- QUEM ORGANIZA ---
                  if (temDono) ...[
                    const Text("ORGANIZADO POR", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey)),
                    const SizedBox(height: 10),
                    
                    // Envolvemos o Container num InkWell para ter clique
                    InkWell(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            // Agora sim: Classe certa (DetailsPage) e parâmetro certo (local)
                            builder: (context) => DetailsPage(local: dono),
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade200),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
                        ),
                        child: Row(
                          children: [
                            // Foto Redonda
                            Container(
                              width: 50, height: 50,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                image: dono['foto_url'] != null 
                                  ? DecorationImage(image: NetworkImage(dono['foto_url']), fit: BoxFit.cover)
                                  : null,
                                color: Colors.grey[200],
                              ),
                              child: dono['foto_url'] == null ? const Icon(Icons.store, color: Colors.grey) : null,
                            ),
                            
                            const SizedBox(width: 15),
                            
                            // Texto (Nome e Endereço)
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(dono['nome'] ?? 'Parceiro', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                                  if (dono['localizacao'] != null)
                                    Text(dono['localizacao'], style: TextStyle(color: Colors.grey[600], fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
                                ],
                              ),
                            ),
                            
                            // Ícone de "Ir para lá"
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFF2D5A27).withOpacity(0.1),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.arrow_forward, color: Color(0xFF2D5A27), size: 20),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 50),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}