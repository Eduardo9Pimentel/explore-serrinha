import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'partner_dashboard.dart';
import 'admin_approval_page.dart';

class PartnerLoginPage extends StatefulWidget {
  const PartnerLoginPage({super.key});

  @override
  State<PartnerLoginPage> createState() => _PartnerLoginPageState();
}

class _PartnerLoginPageState extends State<PartnerLoginPage> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;

  // ⚠️ AGORA O ADMIN É O RDDESIGNS
  final String _emailAdmin = 'rddesigns21@gmail.com'; 

  Future<void> _signIn() async {
    setState(() => _isLoading = true);
    try {
      final supabase = Supabase.instance.client;
      
      final AuthResponse response = await supabase.auth.signInWithPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      if (response.user != null) {
        if (!mounted) return;
        final emailLogado = response.user!.email;

        // LÓGICA DO PORTEIRO
        if (emailLogado == _emailAdmin) {
          // É o Rddesigns -> Vai pro Admin (Aprovar eventos)
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const AdminApprovalPage()));
        } else {
          // É o Eduardo (ou qualquer outro) -> Vai pro Painel da Loja (Criar eventos)
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const PartnerDashboard()));
        }
      }
    } on AuthException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Erro: ${e.message}"), backgroundColor: Colors.red));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Erro inesperado"), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _loginRapido(String email, String senha) {
    _emailController.text = email;
    _passwordController.text = senha;
    _signIn(); 
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FBF8),
      appBar: AppBar(title: const Text("Acesso Restrito"), backgroundColor: const Color(0xFF2D5A27), foregroundColor: Colors.white),
      body: Padding(
        padding: const EdgeInsets.all(25.0),
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.lock_outline, size: 80, color: Color(0xFF2D5A27)),
              const SizedBox(height: 20),
              const Text("Área Restrita", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 30),
              
              TextField(
                controller: _emailController,
                decoration: const InputDecoration(labelText: "Email", border: OutlineInputBorder(), prefixIcon: Icon(Icons.email)),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: _passwordController,
                decoration: const InputDecoration(labelText: "Senha", border: OutlineInputBorder(), prefixIcon: Icon(Icons.lock)),
                obscureText: true,
              ),
              const SizedBox(height: 30),
        
              if (_isLoading)
                const CircularProgressIndicator(color: Color(0xFF2D5A27))
              else
                Column(
                  children: [
                    SizedBox(width: double.infinity, child: ElevatedButton(onPressed: _signIn, style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2D5A27), padding: const EdgeInsets.symmetric(vertical: 15)), child: const Text("ACESSAR", style: TextStyle(color: Colors.white)))),
                    
                    const SizedBox(height: 40),
                    const Divider(),
                    const Text("⚡ ACESSO RÁPIDO (DEV) ⚡", style: TextStyle(fontSize: 12, color: Colors.grey, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    
                    // BOTÃO ROXO: ADMIN (RDDESIGNS)
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.admin_panel_settings, color: Colors.purple),
                        label: const Text("Entrar como ADMIN (Rddesigns)"),
                        onPressed: () => _loginRapido("rddesigns21@gmail.com", "Remoto@20"),
                        style: OutlinedButton.styleFrom(foregroundColor: Colors.purple, side: const BorderSide(color: Colors.purple)),
                      ),
                    ),
                    
                    const SizedBox(height: 10),

                    // BOTÃO AZUL: PARCEIRO (EDUARDO)
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.storefront, color: Colors.blue),
                        label: const Text("Entrar como PARCEIRO (Eduardo)"),
                        onPressed: () => _loginRapido("eduardopimentelctt@gmail.com", "Remoto@20"),
                        style: OutlinedButton.styleFrom(foregroundColor: Colors.blue, side: const BorderSide(color: Colors.blue)),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}