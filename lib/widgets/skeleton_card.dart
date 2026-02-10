import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class SkeletonCard extends StatelessWidget {
  const SkeletonCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 25),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        // Sombra leve para parecer com o card real
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Shimmer.fromColors(
        baseColor: Colors.grey[300]!,     // Cinza mais escuro
        highlightColor: Colors.grey[100]!, // Cinza mais claro (o brilho)
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. O QUADRADO DA IMAGEM (Cinza grande)
            Container(
              height: 200,
              width: double.infinity,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                ),
              ),
            ),
            
            // 2. AS LINHAS DE TEXTO (Simulando Título e Descrição)
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Título (Barra grossa)
                  Container(height: 20, width: 150, color: Colors.white),
                  const SizedBox(height: 10),
                  
                  // Subtítulo (Barra fina)
                  Container(height: 12, width: 100, color: Colors.white),
                  const SizedBox(height: 15),
                  
                  // Descrição (Duas linhas)
                  Container(height: 12, width: double.infinity, color: Colors.white),
                  const SizedBox(height: 8),
                  Container(height: 12, width: 200, color: Colors.white),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}