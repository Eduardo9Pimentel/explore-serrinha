import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminApprovalPage extends StatefulWidget {
  const AdminApprovalPage({super.key});

  @override
  State<AdminApprovalPage> createState() => _AdminApprovalPageState();
}

class _AdminApprovalPageState extends State<AdminApprovalPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _supabase = Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  // --- BUSCA DADOS DO DASHBOARD ---
  // --- BUSCA DADOS DO DASHBOARD (VERSÃO CORRIGIDA FINAL) ---
  Future<Map<String, int>> _carregarDashboard() async {
    
    // 1. Total de Parceiros
    final parceiros = await _supabase
        .from('estabelecimentos')
        .count(); 
        
    // 2. Eventos Ativos
    // REMOVEMOS O .select('*') -> Agora retorna direto o int
    final ativos = await _supabase
        .from('eventos')
        .count() 
        .eq('status', 'aprovado');

    // 3. Eventos Pendentes
    // REMOVEMOS O .select('*')
    final pendentes = await _supabase
        .from('eventos')
        .count()
        .eq('status', 'pendente');

    // 4. Total Geral
    final total = await _supabase
        .from('eventos')
        .count();

    return {
      'parceiros': parceiros,
      'ativos': ativos,
      'pendentes': pendentes,
      'total_eventos': total,
    };
  }

  // 👇 FUNÇÃO NOVA PARA LIGAR/DESLIGAR DESTAQUE
  Future<void> _toggleDestaque(int id, bool novoValor) async {
    try {
      await _supabase.from('estabelecimentos').update({
        'is_destaque': novoValor
      }).eq('id', id);
      setState(() {}); // Atualiza a tela pra ver a mudança
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Erro: $e")));
    }
  }

  // --- AÇÃO DE APROVAR/REJEITAR ---
  Future<void> _processarEvento(Map<String, dynamic> evento, String novoStatus) async {
  bool querNotificar = false;

  if (novoStatus == 'aprovado') {
    querNotificar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Confirmar Aprovação"),
        content: Text("Deseja enviar notificação para:\n'${evento['titulo']}'?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false), 
            child: const Text("SÓ APROVAR", style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            child: const Text("APROVAR E NOTIFICAR AGORA"),
          ),
        ],
      ),
    ) ?? false;
  }

  try {
    // 1. Atualiza o status no banco
    await _supabase.from('eventos').update({
      'status': novoStatus,
      'enviar_notificacao': querNotificar,
    }).eq('id', evento['id']);

    // 2. Dispara a notificação real usando os dados do evento
    if (querNotificar) {
      await _supabase.from('notificacoes').insert({
        'titulo': evento['titulo'], // USA O TÍTULO REAL (Ex: "Roda de Samba")
        'mensagem': evento['descricao'], // USA A DESCRIÇÃO REAL
        'tipo': 'evento_novo',
        'link_id': evento['id'],
        'para_todos': true
      });
      
      // O que acontece aqui: O seu PWA (que já testamos) vai ler essa nova 
      // linha na tabela e mostrar no celular do usuário exatamente 
      // o que o dono do evento escreveu!
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(querNotificar ? "Notificação enviada com sucesso!" : "Evento aprovado!"),
      backgroundColor: Colors.green,
    ));
    
    setState(() {}); 
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Erro: $e")));
  }
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        // REMOVIDO O EMOJI 🛰️ PARA CORRIGIR O ERRO DE FONTE
        title: const Text("Central de Comando", style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF1B3318),
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.amber,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          // REMOVIDOS OS EMOJIS DAS ABAS TAMBÉM
          tabs: const [
            Tab(text: "PENDENTES", icon: Icon(Icons.gavel)),
            Tab(text: "VITRINE", icon: Icon(Icons.star)),
            Tab(text: "AUDITORIA", icon: Icon(Icons.visibility)),
            Tab(text: "DASHBOARD", icon: Icon(Icons.analytics)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildAbaPendentes(),
          _buildAbaDestaques(),
          _buildAbaAuditoria(),
          _buildAbaDashboard(),
        ],
      ),
    );
  }

  // --- ABA 1: MODERAÇÃO ---
  Widget _buildAbaPendentes() {
    return StreamBuilder(
      stream: _supabase.from('eventos').stream(primaryKey: ['id']).eq('status', 'pendente').order('created_at'),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final lista = snapshot.data as List<dynamic>;
        
        if (lista.isEmpty) {
          return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.done_all, size: 60, color: Colors.green), Text("Tudo limpo por aqui.")]));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: lista.length,
          itemBuilder: (context, index) {
            final evento = lista[index];
            return Card(
              elevation: 4,
              margin: const EdgeInsets.only(bottom: 16),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Column(
                children: [
                  if (evento['foto_url'] != null && evento['foto_url'] != "")
                    Container(
                      height: 150,
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                        image: DecorationImage(image: NetworkImage(evento['foto_url']), fit: BoxFit.cover),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(evento['titulo'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                        const SizedBox(height: 5),
                        Text(evento['descricao'] ?? '', maxLines: 2, overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 15),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                icon: const Icon(Icons.close, color: Colors.red),
                                label: const Text("REJEITAR", style: TextStyle(color: Colors.red)),
                                onPressed: () => _processarEvento(evento, 'rejeitado'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: ElevatedButton.icon(
                                icon: const Icon(Icons.check, color: Colors.white),
                                label: const Text("APROVAR", style: TextStyle(color: Colors.white)),
                                style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                                onPressed: () => _processarEvento(evento, 'aprovado'),
                              ),
                            ),
                          ],
                        )
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // --- ABA 2: AUDITORIA ---
  Widget _buildAbaAuditoria() {
    return StreamBuilder(
      stream: _supabase.from('audit_logs').stream(primaryKey: ['id']).order('created_at', ascending: false).limit(50),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Center(child: Text("Configure o SQL de Auditoria."));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        
        final logs = snapshot.data as List<dynamic>;
        if (logs.isEmpty) return const Center(child: Text("Nenhuma atividade registrada."));

        return ListView.builder(
          itemCount: logs.length,
          itemBuilder: (context, index) {
            final log = logs[index];
            final acao = log['acao'] ?? '';
            final tabela = log['tabela'] ?? '';
            final dataNova = log['dados_novos'];
            
            Color cor = Colors.blue;
            IconData icone = Icons.info;
            String textoDetalhe = "";

            if (acao == 'EDICAO') {
              cor = Colors.orange;
              icone = Icons.edit;
              if (dataNova != null && dataNova['nome'] != null) {
                textoDetalhe = "Nome: ${dataNova['nome']}";
              }
            } else if (acao == 'CRIACAO') {
              cor = Colors.green;
              icone = Icons.add_circle;
              textoDetalhe = "Novo item criado.";
            } else if (acao == 'EXCLUSAO') {
              cor = Colors.red;
              icone = Icons.delete;
              textoDetalhe = "Item ID ${log['record_id']} removido.";
            }

            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              child: ListTile(
                leading: CircleAvatar(backgroundColor: cor.withOpacity(0.1), child: Icon(icone, color: cor)),
                title: Text("$acao em $tabela", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                subtitle: Text(textoDetalhe, maxLines: 2, overflow: TextOverflow.ellipsis),
                trailing: Text(
                  DateTime.parse(log['created_at']).toLocal().toString().substring(11, 16),
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ),
            );
          },
        );
      },
    );
  }

  // --- ABA 3: DASHBOARD (COM DADOS REAIS) ---
  Widget _buildAbaDashboard() {
    return FutureBuilder<Map<String, int>>(
      future: _carregarDashboard(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text("Erro ao carregar dados: ${snapshot.error}"));
        }

        final dados = snapshot.data!;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Visão Geral", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 15),
              
              Row(
                children: [
                  _buildCardMetric(
                    "Parceiros", 
                    dados['parceiros'].toString(), 
                    Icons.store, 
                    Colors.blue
                  ),
                  _buildCardMetric(
                    "Eventos Ativos", 
                    dados['ativos'].toString(), 
                    Icons.event_available, 
                    Colors.green
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  // Substituímos "Usuários" por "Total de Eventos" pois Usuários requer permissão especial
                  _buildCardMetric(
                    "Total Eventos", 
                    dados['total_eventos'].toString(), 
                    Icons.folder_copy, 
                    Colors.purple
                  ),
                  // "Aguardando" significa eventos Pendentes
                  _buildCardMetric(
                    "Aguardando", 
                    dados['pendentes'].toString(), 
                    Icons.timer, 
                    Colors.orange
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCardMetric(String titulo, String valor, IconData icone, Color cor) {
    return Expanded(
      child: Card(
        color: cor,
        elevation: 4,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icone, color: Colors.white, size: 30),
              const SizedBox(height: 10),
              Text(valor, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
              Text(titulo, style: const TextStyle(color: Colors.white70, fontSize: 14)),
            ],
          ),
        ),
      ),
    );
  }
  // 👇 WIDGET NOVO INTEIRO
  Widget _buildAbaDestaques() {
    return Column(
      children: [
        // Faixa amarela de aviso
        Container(
          padding: const EdgeInsets.all(12),
          color: Colors.amber[100],
          child: Row(
            children: const [
              Icon(Icons.lightbulb, color: Colors.orange),
              SizedBox(width: 10),
              Expanded(child: Text("Ative a chave para o local aparecer no topo da Home. Tente manter entre 3 e 5 destaques.", style: TextStyle(fontSize: 12))),
            ],
          ),
        ),
        
        // Lista de Parceiros
        Expanded(
          child: StreamBuilder(
            // Busca parceiros ativos, ordenando quem é destaque primeiro
            stream: _supabase.from('estabelecimentos')
                .stream(primaryKey: ['id'])
                .eq('ativo_parceiro', true)
                .order('is_destaque', ascending: false)
                .order('nome', ascending: true),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              
              final lista = snapshot.data as List<dynamic>;

              if (lista.isEmpty) return const Center(child: Text("Nenhum parceiro ativo."));

              return ListView.builder(
                padding: const EdgeInsets.all(10),
                itemCount: lista.length,
                itemBuilder: (context, index) {
                  final loja = lista[index];
                  final isDestaque = loja['is_destaque'] ?? false;
                  final temFoto = loja['foto_url'] != null && loja['foto_url'] != "";

                  return Card(
                    // Fica verdinho se tiver ligado
                    color: isDestaque ? Colors.green[50] : Colors.white,
                    elevation: 2,
                    margin: const EdgeInsets.only(bottom: 10),
                    child: SwitchListTile(
                      // Título e Subtítulo
                      title: Text(loja['nome'] ?? 'Sem nome', style: TextStyle(fontWeight: FontWeight.bold, color: isDestaque ? Colors.green[800] : Colors.black)),
                      subtitle: Text(temFoto ? "📸 Foto OK" : "⚠️ Sem foto (Não vai aparecer)", style: TextStyle(color: temFoto ? Colors.grey : Colors.red, fontSize: 12)),
                      
                      // Mini foto do lado
                      secondary: Container(
                        width: 50, height: 50,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: Colors.grey[200],
                          image: temFoto ? DecorationImage(image: NetworkImage(loja['foto_url']), fit: BoxFit.cover) : null,
                        ),
                        child: !temFoto ? const Icon(Icons.image_not_supported) : null,
                      ),
                      
                      // O Botão Mágico
                      value: isDestaque,
                      activeColor: Colors.green,
                      onChanged: (val) {
                        if (val && !temFoto) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Esse parceiro precisa de foto para ser destaque!")));
                          return;
                        }
                        _toggleDestaque(loja['id'], val);
                      },
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}