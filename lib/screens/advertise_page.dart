import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'partner_login.dart';

class AdvertisePage extends StatefulWidget {
  const AdvertisePage({super.key});

  @override
  State<AdvertisePage> createState() => _AdvertisePageState();
}

class _AdvertisePageState extends State<AdvertisePage> {
  // Controladores dos campos de texto
  final _nomeController = TextEditingController();
  final _empresaController = TextEditingController();
  
  // Variável para o Dropdown (Select)
  String? _categoriaSelecionada;

  // Lista de categorias disponíveis no App
  final List<String> _categorias = [
    'Gastronomia (Restaurante/Bar)',
    'Hospedagem (Hotel/Pousada)',
    'Eventos/Festas',
    'Trilhas & Turismo',
    'Comércio Local',
    'Serviços'
  ];

  Future<void> _enviarParaWhatsApp() async {
    // 1. Validação simples
    if (_nomeController.text.isEmpty || _empresaController.text.isEmpty || _categoriaSelecionada == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Por favor, preencha todos os campos antes de enviar.")),
      );
      return;
    }

    // 2. Monta a mensagem bonitinha
    final texto = 
      "Olá! Tenho interesse em anunciar no *App da Serrinha*.\n\n"
      "👤 *Nome:* ${_nomeController.text}\n"
      "🏠 *Empresa:* ${_empresaController.text}\n"
      "📂 *Categoria:* $_categoriaSelecionada\n\n"
      "Gostaria de saber os valores e como funciona.";

    // 3. Abre o WhatsApp do Edu
    // ⚠️ SUBSTITUA PELO SEU NÚMERO REAL (Formato: 55 + DDD + Numero)
    const phone = "5524993169377"; 
    
    final message = Uri.encodeComponent(texto);
    final url = Uri.parse("https://wa.me/$phone?text=$message");

    try {
      if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
        throw 'Erro ao abrir WhatsApp';
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Erro: $e")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1B3318), // Verde escuro da identidade
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      // SingleChildScrollView é vital para o teclado não cobrir o botão
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.rocket_launch, size: 50, color: Colors.amber),
            const SizedBox(height: 15),
            const Text(
              "Traga seu negócio\npara a Serrinha.",
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              "Preencha os dados abaixo e fale diretamente com nosso time comercial no WhatsApp.",
              style: TextStyle(fontSize: 14, color: Colors.white.withOpacity(0.8)),
            ),
            const SizedBox(height: 30),

            // --- FORMULÁRIO ---
            
            // 1. Nome
            const Text("Seu Nome", style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _buildTextField(controller: _nomeController, hint: "Ex: João Silva", icon: Icons.person),
            
            const SizedBox(height: 20),

            // 2. Nome da Empresa
            const Text("Nome do Negócio", style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            _buildTextField(controller: _empresaController, hint: "Ex: Pizzaria do João", icon: Icons.store),

            const SizedBox(height: 20),

            // 3. Categoria (Dropdown)
            const Text("Categoria de Anúncio", style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: _categoriaSelecionada,
                  hint: const Text("Selecione onde quer aparecer"),
                  isExpanded: true,
                  icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF1B3318)),
                  items: _categorias.map((String categoria) {
                    return DropdownMenuItem<String>(
                      value: categoria,
                      child: Text(categoria),
                    );
                  }).toList(),
                  onChanged: (novoValor) {
                    setState(() {
                      _categoriaSelecionada = novoValor;
                    });
                  },
                ),
              ),
            ),

            const SizedBox(height: 40),

            // BOTÃO DE ENVIAR
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton.icon(
                onPressed: _enviarParaWhatsApp,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF25D366), // Verde WhatsApp
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                icon: const Icon(Icons.chat, color: Colors.white),
                label: const Text(
                  "ENVIAR PROPOSTA",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                ),
              ),
            ),

            const SizedBox(height: 20),
            
            // Link de Login (Mantido discreto)
            Center(
              child: TextButton(
                onPressed: () {
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const PartnerLoginPage()));
                },
                child: const Text("Já sou parceiro e quero entrar", style: TextStyle(color: Colors.white54)),
              ),
            ),
            
            // Espaço extra para scroll em telas pequenas
            const SizedBox(height: 50),
          ],
        ),
      ),
    );
  }

  // Widget auxiliar para os campos de texto ficarem padronizados
  Widget _buildTextField({required TextEditingController controller, required String hint, required IconData icon}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: TextField(
        controller: controller,
        decoration: InputDecoration(
          hintText: hint,
          prefixIcon: Icon(icon, color: Colors.grey),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 15, horizontal: 10),
        ),
      ),
    );
  }
}