import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:any_link_preview/any_link_preview.dart';

class UniversalImage extends StatelessWidget {
  final String? imageUrl;
  final BoxFit fit;

  const UniversalImage({
    super.key,
    required this.imageUrl,
    this.fit = BoxFit.cover,
  });

  // Función auxiliar para saber si parece una imagen directa
  bool _isDirectImage(String url) {
    final lower = url.toLowerCase();
    return lower.endsWith('.jpg') ||
        lower.endsWith('.jpeg') ||
        lower.endsWith('.png') ||
        lower.endsWith('.webp') ||
        lower.endsWith('.gif');
  }

  @override
  Widget build(BuildContext context) {
    // 1. Si no hay URL, mostramos icono por defecto
    if (imageUrl == null || imageUrl!.isEmpty) {
      return Container(
        color: Colors.grey[200],
        child: const Center(
          child: Icon(Icons.image_not_supported, color: Colors.grey, size: 40),
        ),
      );
    }

    final url = imageUrl!;

    // 2. Si parece una imagen directa (.jpg, .png), usamos el método rápido (Cached)
    if (_isDirectImage(url)) {
      return CachedNetworkImage(
        imageUrl: url,
        fit: fit,
        placeholder: (context, url) => Container(
          color: Colors.grey[200],
          child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
        ),
        // 3. Si falla la carga directa, INTENTAMOS usar el Preview como respaldo
        errorWidget: (context, error, stackTrace) {
          return _buildLinkPreview(url);
        },
      );
    }

    // 4. Si NO parece imagen directa (es un link de web), usamos Preview directamente
    return _buildLinkPreview(url);
  }

  Widget _buildLinkPreview(String url) {
    return AnyLinkPreview(
      link: url,
      displayDirection: UIDirection.uiDirectionVertical,
      showMultimedia: true, // Intenta mostrar video/imagen grande
      bodyMaxLines: 1,
      bodyTextOverflow: TextOverflow.ellipsis,
      titleStyle: const TextStyle(
        color: Colors.black,
        fontWeight: FontWeight.bold,
        fontSize: 12,
      ),
      bodyStyle: const TextStyle(color: Colors.grey, fontSize: 10),
      errorBody: 'No se pudo cargar la imagen',
      errorTitle: 'Enlace no válido',
      errorWidget: Container(
        color: Colors.grey[200],
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.broken_image, color: Colors.grey),
            SizedBox(height: 5),
            Text(
              "Enlace no visualizable",
              style: TextStyle(fontSize: 10, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
      cache: const Duration(days: 7),
      backgroundColor: Colors.white,
      borderRadius: 0,
      removeElevation: true,
      boxShadow: const [],
      onTap: () {}, // Deshabilitamos el tap para que no abra el navegador
    );
  }
}