import 'dart:io';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';

class PartnerDashboard extends StatefulWidget {
  const PartnerDashboard({super.key});

  @override
  State<PartnerDashboard> createState() => _PartnerDashboardState();
}

class _PartnerDashboardState extends State<PartnerDashboard> {
  bool _isLoading = true;
  int? _estabelecimentoId;
  
  // Imagens
  String? _currentFotoUrl;
  File? _fotoCapa;
  final List<String> _galeria = [];
  
  // NOVAS VARIÁVEIS 
  String? _categoriaSelecionada;
  bool _ativoParceiro = true; // Controle dele
  final _comodidadesController = TextEditingController();
  final List<String> _categorias = ['restaurante', 'hospedagem', 'trilha', 'comercio', 'servicos'];

  // Campos de Texto (QUE EU TINHA APAGADO SEM QUERER)
  final _nomeController = TextEditingController();
  final _descricaoController = TextEditingController();
  final _localizacaoController = TextEditingController(); // Endereço ou ponto de ref.
  double? _latitude;
  double? _longitude;

  @override
  void initState() {
    super.initState();
    _carregarDados();
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _descricaoController.dispose();
    _localizacaoController.dispose();
    super.dispose();
  }

  Future<void> _carregarDados() async {
    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    try {
      // Busca o estabelecimento vinculado a este usuário
      final data = await Supabase.instance.client
          .from('estabelecimentos')
          .select()
          .eq('dono_id', user.id)
          .single();

      setState(() {
        _estabelecimentoId = data['id'];
        
        // Preenche os campos de texto
        _nomeController.text = data['nome'] ?? '';
        _descricaoController.text = data['descricao'] ?? '';
        _localizacaoController.text = data['localizacao'] ?? ''; 
        if (data['latitude'] != null) _latitude = data['latitude'];
        if (data['longitude'] != null) _longitude = data['longitude'];
        _comodidadesController.text = data['comodidades'] ?? ''; 
        _ativoParceiro = data['ativo_parceiro'] ?? true;
        if (_categorias.contains(data['categoria'])) {
          _categoriaSelecionada = data['categoria'];
        }
        // Ou 'endereco' dependendo do seu banco

        // Preenche imagens
        _currentFotoUrl = data['foto_url'];
        if (data['galeria'] != null) {
          _galeria.clear();
          for (var item in data['galeria']) {
            _galeria.add(item.toString());
          }
        }
        _isLoading = false;
      });
    } catch (e) {
      print("Erro ao carregar dados: $e");
      setState(() => _isLoading = false);
    }
  }

  // --- FUNÇÕES DE IMAGEM ---
  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() {
        _fotoCapa = File(image.path);
      });
    }
  }

  Future<String?> _uploadImageGenerico() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    
    if (image == null) return null;

    // Gera nome único
    final fileExt = image.path.split('.').last;
    final fileName = '${DateTime.now().millisecondsSinceEpoch}.$fileExt';
    final filePath = 'uploads/$fileName'; 

    try {
      // 1. Lê os dados da imagem em memória (Funciona Web e Mobile)
      final bytes = await image.readAsBytes();

      // 2. Faz o upload dos bytes para o bucket 'estabelecimentos'
      await Supabase.instance.client.storage
          .from('estabelecimentos') 
          .uploadBinary(
            filePath, 
            bytes,
            fileOptions: FileOptions(contentType: image.mimeType), // Ajuda o navegador a saber que é imagem
          );

      // 3. Pega a URL pública
      final imageUrl = Supabase.instance.client.storage
          .from('estabelecimentos')
          .getPublicUrl(filePath);

      return imageUrl;

    } catch (e) {
      // MOSTRA O ERRO REAL NA TELA
      print("ERRO UPLOAD: $e"); // Veja no terminal também
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Erro Técnico: $e"), 
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        )
      );
      return null;
    }
  }

  Future<void> _adicionarFotoGaleria() async {
    String? url = await _uploadImageGenerico();
    if (url != null) {
      setState(() {
        _galeria.add(url);
      });
    }
  }

  // --- ATUALIZAR DADOS (TEXTO + FOTOS) ---
  Future<void> _atualizarDados() async {
    if (_estabelecimentoId == null) return;

    setState(() => _isLoading = true);

    try {
      String? novaCapaUrl = _currentFotoUrl;
      
      // Se trocou a capa, faz upload
      if (_fotoCapa != null) {
         final bytes = await _fotoCapa!.readAsBytes();
         final fileName = 'capa_${DateTime.now().millisecondsSinceEpoch}.jpg';
         await Supabase.instance.client.storage.from('estabelecimentos').uploadBinary(fileName, bytes);
         novaCapaUrl = Supabase.instance.client.storage.from('estabelecimentos').getPublicUrl(fileName);
      }

      // Atualiza tudo no Banco
      await Supabase.instance.client.from('estabelecimentos').update({
        'nome': _nomeController.text,
        'descricao': _descricaoController.text,
        'localizacao': _localizacaoController.text,
        'latitude': _latitude,
        'longitude': _longitude,
        
        // NOVOS CAMPOS (ADICIONE ISSO)
        'categoria': _categoriaSelecionada,
        'comodidades': _comodidadesController.text,
        'ativo_parceiro': _ativoParceiro,
        
        'foto_url': novaCapaUrl,
        'galeria': _galeria,
      }).eq('id', _estabelecimentoId!);

      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("✅ Dados atualizados com sucesso!")));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Erro ao atualizar: $e")));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // --- CRIAR EVENTO ---
  // --- CRIAR EVENTO (VERSÃO PRO 2.0) ---
  Future<void> _criarEventoReal() async {
    final tituloController = TextEditingController();
    final descController = TextEditingController();
    
    List<String> fotosEvento = []; 
    
    DateTime dataSelecionada = DateTime.now();
    TimeOfDay horaSelecionada = TimeOfDay.now();
    bool ePrazo = false; 
    bool enviando = false;

    // Função interna para Data/Hora
    Future<void> selecionarDataHora(StateSetter setStateDialog) async {
      final date = await showDatePicker(
        context: context,
        initialDate: dataSelecionada,
        firstDate: DateTime.now(),
        lastDate: DateTime(2030),
        builder: (context, child) => Theme(data: ThemeData.light().copyWith(colorScheme: const ColorScheme.light(primary: Color(0xFF2D5A27))), child: child!),
      );
      
      if (date == null) return;

      TimeOfDay time = TimeOfDay.now();
      if (!ePrazo) {
        final t = await showTimePicker(
          context: context,
          initialTime: horaSelecionada,
          builder: (context, child) => Theme(data: ThemeData.light().copyWith(colorScheme: const ColorScheme.light(primary: Color(0xFF2D5A27))), child: child!),
        );
        if (t != null) time = t;
      } else {
        time = const TimeOfDay(hour: 23, minute: 59);
      }

      setStateDialog(() {
        dataSelecionada = DateTime(date.year, date.month, date.day, time.hour, time.minute);
        horaSelecionada = time;
      });
    }

    // Função interna para adicionar foto
    Future<void> adicionarFoto(StateSetter setStateDialog) async {
      final url = await _uploadImageGenerico(); 
      if (url != null) {
        setStateDialog(() {
          fotosEvento.add(url);
        });
      }
    }

    // Função interna para remover foto
    void removerFoto(StateSetter setStateDialog, int index) {
      setStateDialog(() {
        fotosEvento.removeAt(index);
      });
    }

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            String textoData;
            if (ePrazo) {
              textoData = "Válido até: ${dataSelecionada.day}/${dataSelecionada.month}";
            } else {
              final min = horaSelecionada.minute.toString().padLeft(2, '0');
              textoData = "${dataSelecionada.day}/${dataSelecionada.month} às ${horaSelecionada.hour}:$min";
            }

            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
              title: const Text("Novo Evento / Promo", style: TextStyle(fontWeight: FontWeight.bold)),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min, // Tenta encolher
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // --- SWITCH (TIPO) ---
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: ePrazo ? Colors.orange.withOpacity(0.1) : const Color(0xFF2D5A27).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: ePrazo ? Colors.orange : const Color(0xFF2D5A27)),
                      ),
                      child: Row(
                        children: [
                          Icon(ePrazo ? Icons.local_offer : Icons.event, color: ePrazo ? Colors.orange : const Color(0xFF2D5A27)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              ePrazo ? "É uma Promoção/Prazo" : "Evento com Hora Marcada",
                              style: TextStyle(fontWeight: FontWeight.bold, color: ePrazo ? Colors.orange[800] : const Color(0xFF2D5A27)),
                            ),
                          ),
                          Switch(
                            value: ePrazo,
                            activeColor: Colors.orange,
                            onChanged: (val) => setStateDialog(() => ePrazo = val),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // --- ÁREA DE FOTOS (CORRIGIDA) ---
                    const Text("Fotos do Evento:", style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    
                    // 👇👇👇 AQUI ESTAVA O ERRO 👇👇👇
                    SizedBox(
                      height: 100,
                      width: double.maxFinite, // <--- ADICIONE ISSO! (O Segredo)
                      child: Row(
                        children: [
                          // 1. Botão Adicionar
                          GestureDetector(
                            onTap: () => adicionarFoto(setStateDialog),
                            child: Container(
                              width: 100,
                              height: 100,
                              margin: const EdgeInsets.only(right: 10),
                              decoration: BoxDecoration(
                                color: Colors.grey[200],
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: Colors.grey.shade400, style: BorderStyle.solid),
                              ),
                              child: const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [Icon(Icons.add_a_photo, color: Colors.grey), Text("Add", style: TextStyle(fontSize: 12, color: Colors.grey))],
                              ),
                            ),
                          ),
                          
                          // 2. Lista Horizontal
                          Expanded(
                            child: ListView.builder(
                              scrollDirection: Axis.horizontal,
                              itemCount: fotosEvento.length,
                              itemBuilder: (context, index) {
                                return Stack(
                                  children: [
                                    Container(
                                      width: 100,
                                      height: 100,
                                      margin: const EdgeInsets.only(right: 10),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(10),
                                        image: DecorationImage(image: NetworkImage(fotosEvento[index]), fit: BoxFit.cover),
                                      ),
                                    ),
                                    Positioned(
                                      top: 2, right: 12,
                                      child: GestureDetector(
                                        onTap: () => removerFoto(setStateDialog, index),
                                        child: Container(
                                          padding: const EdgeInsets.all(2),
                                          decoration: const BoxDecoration(color: Colors.red, shape: BoxShape.circle),
                                          child: const Icon(Icons.close, size: 14, color: Colors.white),
                                        ),
                                      ),
                                    ),
                                    if (index == 0) 
                                      Positioned(bottom: 0, left: 0, right: 10, child: Container(color: Colors.black54, child: const Text("Capa", textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 10))))
                                  ],
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    // 👆👆👆 FIM DA CORREÇÃO 👆👆👆

                    const SizedBox(height: 15),

                    // CAMPOS
                    TextField(controller: tituloController, decoration: const InputDecoration(labelText: "Título", border: OutlineInputBorder())),
                    const SizedBox(height: 10),
                    TextField(controller: descController, maxLines: 3, decoration: const InputDecoration(labelText: "Descrição", border: OutlineInputBorder())),
                    const SizedBox(height: 15),
                    
                    // BOTÃO DATA
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: OutlinedButton.icon(
                        onPressed: () => selecionarDataHora(setStateDialog),
                        icon: Icon(Icons.calendar_month, color: ePrazo ? Colors.orange : const Color(0xFF2D5A27)),
                        label: Text(textoData, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: ePrazo ? Colors.orange : const Color(0xFF2D5A27))),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancelar")),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2D5A27)),
                  onPressed: enviando ? null : () async {
                    if (tituloController.text.isEmpty || _estabelecimentoId == null) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Coloque um título!")));
                      return;
                    }
                    if (fotosEvento.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Adicione pelo menos uma foto!")));
                      return;
                    }
                    
                    setStateDialog(() => enviando = true);

                    try {
                      await Supabase.instance.client.from('eventos').insert({
                        'titulo': tituloController.text,
                        'descricao': descController.text,
                        'data_evento': dataSelecionada.toIso8601String(),
                        'estabelecimento_id': _estabelecimentoId,
                        'status': 'pendente',
                        'tipo': ePrazo ? 'promocao' : 'evento',
                        'e_prazo': ePrazo,
                        'foto_url': fotosEvento.first,
                        'galeria': fotosEvento,
                      });

                      if (!mounted) return;
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("✅ Solicitação enviada!")));
                      setState(() {}); 
                    } catch (e) {
                      print(e);
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Erro: $e")));
                    }
                  },
                  child: Text(enviando ? "Enviando..." : "CRIAR AGORA", style: const TextStyle(color: Colors.white)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // --- WIDGETS AUXILIARES ---
  Widget _buildGalleryGrid() {
    if (_galeria.isEmpty) return const Text("Nenhuma foto na galeria.");
    
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 10, mainAxisSpacing: 10),
      itemCount: _galeria.length,
      itemBuilder: (context, index) {
        return Stack(
          children: [
            Positioned.fill(child: ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.network(_galeria[index], fit: BoxFit.cover))),
            Positioned(
              top: 0, right: 0,
              child: GestureDetector(
                onTap: () => setState(() => _galeria.removeAt(index)),
                child: Container(color: Colors.red, child: const Icon(Icons.close, color: Colors.white, size: 16)),
              ),
            )
          ],
        );
      },
    );
  }

  Widget _buildHistoricoEventos() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 0, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Histórico Recente",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF2D5A27)),
              ),
              // AVISO VISUAL CLARO
              Text(
                "(Exibindo apenas os 3 últimos)",
                style: TextStyle(fontSize: 12, color: Colors.grey, fontStyle: FontStyle.italic),
              ),
            ],
          ),
        ),
        
        if (_estabelecimentoId == null) 
          const Padding(
            padding: EdgeInsets.all(8.0),
            child: Text("Carregando..."),
          ),

        if (_estabelecimentoId != null)
        StreamBuilder(
          stream: Supabase.instance.client
              .from('eventos')
              .stream(primaryKey: ['id'])
              .eq('estabelecimento_id', _estabelecimentoId!) 
              .order('created_at', ascending: false)
              .limit(3), // <--- A MÁGICA: SÓ TRAZ 3, O RESTO O BANCO SEGURA
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Text("Erro: ${snapshot.error}", style: const TextStyle(color: Colors.red));
            }
            
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            
            final lista = snapshot.data as List;
            
            if (lista.isEmpty) {
              return Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(10)),
                child: const Row(
                  children: [
                    Icon(Icons.history, color: Colors.grey),
                    SizedBox(width: 10),
                    Expanded(child: Text("Nenhum evento recente.", style: TextStyle(color: Colors.grey))),
                  ],
                ),
              );
            }

            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: lista.length,
              itemBuilder: (context, index) {
                final evento = lista[index];
                final status = (evento['status'] ?? 'pendente').toString().toLowerCase();
                
                // 1. Pega a data do evento para saber se já acabou
                DateTime? dataEvento;
                if (evento['data_evento'] != null) {
                  dataEvento = DateTime.tryParse(evento['data_evento'].toString());
                }
                
                // Verifica se já passou (expiro)
                bool jaPassou = dataEvento != null && dataEvento.isBefore(DateTime.now());

                // 2. Define o visual
                Color corStatus = Colors.orange;
                IconData iconeStatus = Icons.access_time;
                String textoStatus = "Em Análise";

                if (jaPassou) {
                  // SE JÁ PASSOU DA DATA:
                  corStatus = Colors.grey;
                  iconeStatus = Icons.flag; // Bandeira de chegada
                  textoStatus = "Finalizado 🏁";
                } else if (status == 'aprovado') {
                  // SE ESTÁ NO FUTURO E APROVADO:
                  corStatus = Colors.green;
                  iconeStatus = Icons.check_circle;
                  textoStatus = "No Ar 🟢";
                } else if (status == 'rejeitado' || status == 'recusado') {
                  corStatus = Colors.red;
                  iconeStatus = Icons.cancel;
                  textoStatus = "Recusado 🔴";
                }

                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  elevation: 2,
                  // Deixa o card meio apagado se já acabou, pra dar destaque aos ativos
                  color: jaPassou ? Colors.grey[50] : Colors.white,
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    leading: Container(
                      width: 50, height: 50,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        image: (evento['foto_url'] != null && evento['foto_url'].toString().isNotEmpty)
                          ? DecorationImage(
                              image: NetworkImage(evento['foto_url']), 
                              fit: BoxFit.cover,
                              // Se finalizou, deixa a foto preto e branco (opcional, mas fica chique)
                              colorFilter: jaPassou ? const ColorFilter.mode(Colors.grey, BlendMode.saturation) : null
                            )
                          : null,
                        color: Colors.grey[200]
                      ),
                      child: (evento['foto_url'] == null || evento['foto_url'] == "") ? const Icon(Icons.event) : null,
                    ),
                    title: Text(
                      evento['titulo'] ?? 'Sem título', 
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        // Risca o título se acabou
                        decoration: jaPassou ? TextDecoration.lineThrough : null,
                        color: jaPassou ? Colors.grey : Colors.black
                      )
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(textoStatus, style: TextStyle(color: corStatus, fontWeight: FontWeight.bold, fontSize: 12)),
                        if (dataEvento != null)
                          Text(
                            "${dataEvento.day}/${dataEvento.month} às ${dataEvento.hour}:${dataEvento.minute.toString().padLeft(2, '0')}",
                            style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                          )
                      ],
                    ),
                    trailing: (status == 'rejeitado' || jaPassou)
                      ? IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.grey),
                          tooltip: "Remover do histórico",
                          onPressed: () async {
                            // Permite apagar do histórico se já acabou ou foi recusado
                            await Supabase.instance.client.from('eventos').delete().eq('id', evento['id']);
                          },
                        )
                      : Icon(iconeStatus, color: corStatus, size: 20),
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Painel do Parceiro", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF2D5A27),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- SEÇÃO 1: DADOS DO ESTABELECIMENTO (Voltou!) ---
            const Text("Informações Básicas", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 15),
            
            TextField(
              controller: _nomeController,
              decoration: const InputDecoration(labelText: "Nome do Estabelecimento", border: OutlineInputBorder(), prefixIcon: Icon(Icons.store)),
            ),
            const SizedBox(height: 15),
            
            TextField(
              controller: _descricaoController,
              maxLines: 3,
              decoration: const InputDecoration(labelText: "Descrição (Sobre nós)", border: OutlineInputBorder(), prefixIcon: Icon(Icons.description)),
            ),
            const SizedBox(height: 15),

            // --- INÍCIO DO BLOCO 4.B ---
            
            // SELEÇÃO DE CATEGORIA
            DropdownButtonFormField<String>(
              value: _categoriaSelecionada,
              decoration: const InputDecoration(
                labelText: "Categoria do Negócio", 
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.category)
              ),
              items: _categorias.map((cat) {
                return DropdownMenuItem(
                  value: cat, 
                  child: Text(cat.toUpperCase()) // Mostra RESTAURANTE, POUSADA...
                );
              }).toList(),
              onChanged: (val) => setState(() => _categoriaSelecionada = val),
            ),
            const SizedBox(height: 15),

            // CAMPO DE DESTAQUES (COMODIDADES)
            TextField(
              controller: _comodidadesController,
              decoration: const InputDecoration(
                labelText: "Destaques / Comodidades", 
                hintText: "Ex: Wi-Fi, Piscina, Pet Friendly, Música ao Vivo",
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.star_outline)
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              "Separe por vírgula. Isso ajuda o turista a filtrar.", 
              style: TextStyle(color: Colors.grey, fontSize: 12)
            ),
            const SizedBox(height: 15),
            
            // --- FIM DO BLOCO 4.B ---

            TextField(
              controller: _localizacaoController,
              decoration: const InputDecoration(labelText: "Localização / Endereço", border: OutlineInputBorder(), prefixIcon: Icon(Icons.map)),
            ),

            const SizedBox(height: 15),

            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _latitude != null ? Colors.green : Colors.grey.shade300),
              ),
              child: Column(
                children: [
                  if (_latitude != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        "✅ Posição Capturada!\nLat: $_latitude\nLong: $_longitude",
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.green[800], fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                    ),
                  SizedBox(
                    width: double.infinity,
                    height: 45,
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.my_location),
                      label: const Text("PEGAR POSIÇÃO NO MAPA"),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF2D5A27),
                        side: const BorderSide(color: Color(0xFF2D5A27)),
                      ),
                      onPressed: () async {
                        // FUNÇÃO RÁPIDA DE PEGAR GPS
                        LocationPermission permission = await Geolocator.checkPermission();
                        if (permission == LocationPermission.denied) {
                          permission = await Geolocator.requestPermission();
                          if (permission == LocationPermission.denied) return;
                        }
                        
                        // Mostra carregando
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Buscando GPS... aguarde."), duration: Duration(seconds: 1)));

                        try {
                          Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
                          setState(() {
                            _latitude = position.latitude;
                            _longitude = position.longitude;
                          });
                        } catch (e) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Erro GPS: $e")));
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text("Use isso quando estiver fisicamente no local.", style: TextStyle(fontSize: 10, color: Colors.grey)),
                ],
              ),
            ),
            const SizedBox(height: 30),

            // CONTROLE DE VISIBILIDADE
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: _ativoParceiro ? Colors.green.withOpacity(0.1) : Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _ativoParceiro ? Colors.green : Colors.red),
              ),
              child: SwitchListTile(
                title: Text(
                  _ativoParceiro ? "Estabelecimento VISÍVEL" : "Estabelecimento OCULTO",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: _ativoParceiro ? Colors.green[800] : Colors.red[800],
                  ),
                ),
                subtitle: Text(
                  _ativoParceiro ? "Os turistas podem te ver." : "Você pausou a exibição.",
                  style: const TextStyle(fontSize: 12),
                ),
                value: _ativoParceiro,
                activeColor: Colors.green,
                onChanged: (val) => setState(() => _ativoParceiro = val),
              ),
            ),
            const SizedBox(height: 20),

            // --- SEÇÃO 2: FOTO DE CAPA ---
            const Text("Foto de Capa", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: _pickImage,
              child: Container(
                height: 200,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.grey[200],
                  borderRadius: BorderRadius.circular(12),
                  image: _fotoCapa != null 
                    ? DecorationImage(image: FileImage(_fotoCapa!), fit: BoxFit.cover)
                    : (_currentFotoUrl != null 
                        ? DecorationImage(image: NetworkImage(_currentFotoUrl!), fit: BoxFit.cover)
                        : null),
                  border: Border.all(color: Colors.grey.shade400),
                ),
                child: _fotoCapa == null && _currentFotoUrl == null
                    ? const Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.camera_alt, size: 40), Text("Toque para alterar")]))
                    : null,
              ),
            ),
            
            const SizedBox(height: 25),

            // --- SEÇÃO 3: GALERIA ---
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Galeria de Fotos", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                TextButton.icon(
                  onPressed: _adicionarFotoGaleria,
                  icon: const Icon(Icons.add_photo_alternate, size: 18),
                  label: const Text("Adicionar"),
                  style: TextButton.styleFrom(foregroundColor: const Color(0xFF2D5A27)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            _buildGalleryGrid(),

            const SizedBox(height: 30),

            // BOTÃO ATUALIZAR
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _atualizarDados,
                icon: const Icon(Icons.save, color: Colors.white),
                label: const Text("ATUALIZAR DADOS", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2D5A27), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
              ),
            ),

            const SizedBox(height: 30),
            const Divider(),
            const SizedBox(height: 20),

            // --- SEÇÃO 4: MARKETING / EVENTOS ---
            const Text("Impulsione suas Vendas 🚀", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 5),
            Text("Divulgue eventos ou promoções para quem está na cidade agora.", style: TextStyle(color: Colors.grey[600])),
            const SizedBox(height: 15),
            
            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                onPressed: _criarEventoReal,
                icon: const Icon(Icons.campaign, color: Color(0xFF2D5A27)),
                label: const Text("DIVULGAR EVENTO / PROMOÇÃO", style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF2D5A27))),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFF2D5A27)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ),

            const SizedBox(height: 40),
            const Divider(thickness: 1),
            
            // LISTA DE HISTÓRICO
            _buildHistoricoEventos(),

            const SizedBox(height: 50),
          ],
        ),
      ),
    );
  }
}