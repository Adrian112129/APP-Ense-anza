import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../widgets/universal_image.dart';

// Enum para criterios de ordenamiento
enum SortCriteria {
  alphabetical,
  length,
  type,
}

class CourseContentScreen extends StatefulWidget {
  final String courseId;
  final String courseTitle;

  const CourseContentScreen({
    super.key,
    required this.courseId,
    required this.courseTitle,
  });

  @override
  State<CourseContentScreen> createState() => _CourseContentScreenState();
}

class _CourseContentScreenState extends State<CourseContentScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  bool _isSorting = false; // Indicador de carga durante ordenamiento

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Mostrar diálogo para agregar contenido
  Future<void> _showAddItemDialog(int totalItems) async {
    final palabraOrigenController = TextEditingController();
    final palabraTraducidaController = TextEditingController();
    final imagenUrlController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    String selectedTipo = 'word'; // Por defecto 'Palabra'
    String? previewImageUrl;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Agregar Contenido'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Dropdown Tipo
                  DropdownButtonFormField<String>(
                    value: selectedTipo,
                    decoration: const InputDecoration(
                      labelText: 'Tipo de Contenido',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.category),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'word',
                        child: Text('Palabra'),
                      ),
                      DropdownMenuItem(
                        value: 'sentence',
                        child: Text('Oración'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() {
                          selectedTipo = value;
                          previewImageUrl = null;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: palabraOrigenController,
                    decoration: InputDecoration(
                      labelText: selectedTipo == 'word'
                          ? 'Palabra en El idioma a aprender'
                          : 'Oración en El idioma a aprender',
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.text_fields),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Por favor ingresa el contenido';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: palabraTraducidaController,
                    decoration: InputDecoration(
                      labelText: selectedTipo == 'word'
                          ? 'Traducción'
                          : 'Traducción de la Oración',
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.translate),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Por favor ingresa la traducción';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: imagenUrlController,
                    decoration: InputDecoration(
                      labelText: 'URL de la Imagen',
                      hintText: selectedTipo == 'sentence'
                          ? 'Opcional para oraciones'
                          : 'Pega enlace de Google Imágenes',
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.image),
                    ),
                    validator: (value) {
                      if (selectedTipo == 'sentence') {
                        return null;
                      }
                      if (value == null || value.isEmpty) {
                        return 'Por favor ingresa la URL de la imagen';
                      }
                      final uri = Uri.tryParse(value);
                      if (uri == null || !uri.hasScheme) {
                        return 'Ingresa una URL válida';
                      }
                      return null;
                    },
                    onChanged: (value) {
                      setDialogState(() {
                        previewImageUrl = null;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  if (imagenUrlController.text.isNotEmpty)
                    OutlinedButton.icon(
                      onPressed: () {
                        final url = imagenUrlController.text.trim();
                        if (url.isNotEmpty) {
                          setDialogState(() {
                            previewImageUrl = url;
                          });
                        }
                      },
                      icon: const Icon(Icons.preview),
                      label: const Text('Vista Previa'),
                    ),
                  if (previewImageUrl != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      height: 150,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: CachedNetworkImage(
                          imageUrl: previewImageUrl!,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => const Center(
                            child: CircularProgressIndicator(),
                          ),
                          errorWidget: (context, url, error) => const Center(
                            child: Icon(
                              Icons.error,
                              color: Colors.red,
                              size: 48,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                palabraOrigenController.dispose();
                palabraTraducidaController.dispose();
                imagenUrlController.dispose();
                Navigator.pop(context);
              },
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  try {
                    // Calcular nuevo orden: total_items + 1
                    final nuevoOrden = totalItems + 1;

                    await FirebaseFirestore.instance
                        .collection('courses')
                        .doc(widget.courseId)
                        .collection('items')
                        .add({
                      'palabra_origen': palabraOrigenController.text.trim(),
                      'palabra_traducida':
                          palabraTraducidaController.text.trim(),
                      'imagen_url': imagenUrlController.text.trim(),
                      'tipo': selectedTipo,
                      'orden': nuevoOrden, // Guardar orden
                      'fecha_creacion': FieldValue.serverTimestamp(),
                    });

                    if (context.mounted) {
                      palabraOrigenController.dispose();
                      palabraTraducidaController.dispose();
                      imagenUrlController.dispose();
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Contenido agregado exitosamente'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Error al guardar: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                }
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }

  // Mostrar diálogo para editar contenido
  Future<void> _showEditItemDialog(
    String itemId,
    Map<String, dynamic> currentData,
  ) async {
    final palabraOrigenController =
        TextEditingController(text: currentData['palabra_origen'] ?? '');
    final palabraTraducidaController =
        TextEditingController(text: currentData['palabra_traducida'] ?? '');
    final imagenUrlController =
        TextEditingController(text: currentData['imagen_url'] ?? '');
    final ordenController = TextEditingController(
      text: (currentData['orden'] ?? 1).toString(),
    );
    final formKey = GlobalKey<FormState>();
    String selectedTipo = currentData['tipo'] as String? ?? 'word';
    String? previewImageUrl;

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Editar Contenido'),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Campo Orden
                  TextFormField(
                    controller: ordenController,
                    decoration: const InputDecoration(
                      labelText: 'Orden',
                      hintText: 'Número de orden',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.numbers),
                    ),
                    keyboardType: TextInputType.number,
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Por favor ingresa el orden';
                      }
                      final orden = int.tryParse(value);
                      if (orden == null || orden < 1) {
                        return 'Ingresa un número válido mayor a 0';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  // Dropdown Tipo
                  DropdownButtonFormField<String>(
                    value: selectedTipo,
                    decoration: const InputDecoration(
                      labelText: 'Tipo de Contenido',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.category),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'word',
                        child: Text('Palabra'),
                      ),
                      DropdownMenuItem(
                        value: 'sentence',
                        child: Text('Oración'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        setDialogState(() {
                          selectedTipo = value;
                          previewImageUrl = null;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: palabraOrigenController,
                    decoration: InputDecoration(
                      labelText: selectedTipo == 'word'
                          ? 'Palabra en Inglés'
                          : 'Oración en Inglés',
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.text_fields),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Por favor ingresa el contenido';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: palabraTraducidaController,
                    decoration: InputDecoration(
                      labelText: selectedTipo == 'word'
                          ? 'Traducción'
                          : 'Traducción de la Oración',
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.translate),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Por favor ingresa la traducción';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: imagenUrlController,
                    decoration: InputDecoration(
                      labelText: 'URL de la Imagen',
                      hintText: selectedTipo == 'sentence'
                          ? 'Opcional para oraciones'
                          : 'Pega enlace de Google Imágenes',
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.image),
                    ),
                    validator: (value) {
                      if (selectedTipo == 'sentence') {
                        return null;
                      }
                      if (value == null || value.isEmpty) {
                        return 'Por favor ingresa la URL de la imagen';
                      }
                      final uri = Uri.tryParse(value);
                      if (uri == null || !uri.hasScheme) {
                        return 'Ingresa una URL válida';
                      }
                      return null;
                    },
                    onChanged: (value) {
                      setDialogState(() {
                        previewImageUrl = null;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                  if (imagenUrlController.text.isNotEmpty)
                    OutlinedButton.icon(
                      onPressed: () {
                        final url = imagenUrlController.text.trim();
                        if (url.isNotEmpty) {
                          setDialogState(() {
                            previewImageUrl = url;
                          });
                        }
                      },
                      icon: const Icon(Icons.preview),
                      label: const Text('Vista Previa'),
                    ),
                  if (previewImageUrl != null) ...[
                    const SizedBox(height: 16),
                    Container(
                      height: 150,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: CachedNetworkImage(
                          imageUrl: previewImageUrl!,
                          fit: BoxFit.cover,
                          placeholder: (context, url) => const Center(
                            child: CircularProgressIndicator(),
                          ),
                          errorWidget: (context, url, error) => const Center(
                            child: Icon(
                              Icons.error,
                              color: Colors.red,
                              size: 48,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                palabraOrigenController.dispose();
                palabraTraducidaController.dispose();
                imagenUrlController.dispose();
                ordenController.dispose();
                Navigator.pop(context);
              },
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  try {
                    await FirebaseFirestore.instance
                        .collection('courses')
                        .doc(widget.courseId)
                        .collection('items')
                        .doc(itemId)
                        .update({
                      'palabra_origen': palabraOrigenController.text.trim(),
                      'palabra_traducida':
                          palabraTraducidaController.text.trim(),
                      'imagen_url': imagenUrlController.text.trim(),
                      'tipo': selectedTipo,
                      'orden': int.parse(ordenController.text.trim()),
                    });

                    if (context.mounted) {
                      palabraOrigenController.dispose();
                      palabraTraducidaController.dispose();
                      imagenUrlController.dispose();
                      ordenController.dispose();
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Contenido actualizado exitosamente'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Error al actualizar: $e'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                }
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }

  // Función para ordenar items masivamente
  Future<void> _sortItems(SortCriteria criteria, List<QueryDocumentSnapshot> docs) async {
    if (docs.isEmpty) return;

    setState(() {
      _isSorting = true;
    });

    try {
      // Paso 1: Ordenar localmente según el criterio
      final sortedDocs = List<QueryDocumentSnapshot>.from(docs);
      
      sortedDocs.sort((a, b) {
        final dataA = a.data() as Map<String, dynamic>;
        final dataB = b.data() as Map<String, dynamic>;
        
        switch (criteria) {
          case SortCriteria.alphabetical:
            final palabraA = (dataA['palabra_origen'] as String? ?? '').toLowerCase();
            final palabraB = (dataB['palabra_origen'] as String? ?? '').toLowerCase();
            return palabraA.compareTo(palabraB);
            
          case SortCriteria.length:
            final palabraA = (dataA['palabra_origen'] as String? ?? '').length;
            final palabraB = (dataB['palabra_origen'] as String? ?? '').length;
            return palabraA.compareTo(palabraB);
            
          case SortCriteria.type:
            final tipoA = (dataA['tipo'] as String? ?? 'word');
            final tipoB = (dataB['tipo'] as String? ?? 'word');
            // Palabras primero (word < sentence)
            if (tipoA == tipoB) {
              // Si son del mismo tipo, ordenar alfabéticamente
              final palabraA = (dataA['palabra_origen'] as String? ?? '').toLowerCase();
              final palabraB = (dataB['palabra_origen'] as String? ?? '').toLowerCase();
              return palabraA.compareTo(palabraB);
            }
            return tipoA.compareTo(tipoB);
        }
      });

      // Paso 2: Usar batch() para actualizar todos los documentos
      final batch = FirebaseFirestore.instance.batch();
      
      for (int i = 0; i < sortedDocs.length; i++) {
        final docRef = FirebaseFirestore.instance
            .collection('courses')
            .doc(widget.courseId)
            .collection('items')
            .doc(sortedDocs[i].id);
        
        batch.update(docRef, {
          'orden': i + 1,
        });
      }

      // Ejecutar batch
      await batch.commit();

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Lista reordenada correctamente'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al reordenar: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSorting = false;
        });
      }
    }
  }

  // Borrar item
  Future<void> _deleteItem(String itemId) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmar eliminación'),
        content: const Text(
            '¿Estás seguro de que deseas eliminar este contenido?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        await FirebaseFirestore.instance
            .collection('courses')
            .doc(widget.courseId)
            .collection('items')
            .doc(itemId)
            .delete();

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Contenido eliminado'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error al eliminar: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.courseTitle),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          // PopupMenuButton para ordenamiento
          Builder(
            builder: (context) => PopupMenuButton<SortCriteria>(
              icon: const Icon(Icons.sort),
              tooltip: 'Ordenar lista',
              onSelected: (criteria) async {
                // Obtener los documentos actuales
                final snapshot = await FirebaseFirestore.instance
                    .collection('courses')
                    .doc(widget.courseId)
                    .collection('items')
                    .get();
                
                if (snapshot.docs.isNotEmpty) {
                  await _sortItems(criteria, snapshot.docs);
                }
              },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: SortCriteria.alphabetical,
                child: Row(
                  children: [
                    Icon(Icons.sort_by_alpha, size: 20),
                    SizedBox(width: 8),
                    Text('Alfabético (A-Z)'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: SortCriteria.length,
                child: Row(
                  children: [
                    Icon(Icons.short_text, size: 20),
                    SizedBox(width: 8),
                    Text('Por Longitud (Cortas primero)'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: SortCriteria.type,
                child: Row(
                  children: [
                    Icon(Icons.category, size: 20),
                    SizedBox(width: 8),
                    Text('Por Tipo (Palabras primero)'),
                  ],
                ),
              ),
            ],
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Buscador
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Buscar por palabra o traducción...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {
                            _searchQuery = '';
                          });
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.grey[100],
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value.toLowerCase();
                });
              },
            ),
          ),
          // Indicador de carga durante ordenamiento
          if (_isSorting)
            Container(
              padding: const EdgeInsets.all(16),
              color: Colors.blue[50],
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Reordenando lista...',
                    style: TextStyle(
                      color: Colors.blue[900],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          // Lista de contenido
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('courses')
                  .doc(widget.courseId)
                  .collection('items')
                  .orderBy('orden', descending: false) // Orden por campo 'orden'
                  .snapshots(),
              builder: (context, snapshot) {
                // Estado de carga
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                // Manejo de errores
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 64,
                          color: Colors.red,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Error: ${snapshot.error}',
                          style: const TextStyle(color: Colors.red),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  );
                }

                // Si no hay datos
                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.credit_card_outlined,
                          size: 80,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'Aún no hay contenido.',
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                                color: Colors.grey[600],
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '¡Agrega el primero!',
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                color: Colors.grey[500],
                              ),
                        ),
                      ],
                    ),
                  );
                }

                // Filtrar documentos según búsqueda
                final allDocs = snapshot.data!.docs;
                final filteredDocs = _searchQuery.isEmpty
                    ? allDocs
                    : allDocs.where((doc) {
                        final data = doc.data() as Map<String, dynamic>;
                        final palabraOrigen =
                            (data['palabra_origen'] as String? ?? '')
                                .toLowerCase();
                        final palabraTraducida =
                            (data['palabra_traducida'] as String? ?? '')
                                .toLowerCase();
                        return palabraOrigen.contains(_searchQuery) ||
                            palabraTraducida.contains(_searchQuery);
                      }).toList();

                // Si no hay resultados de búsqueda
                if (_searchQuery.isNotEmpty && filteredDocs.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.search_off,
                          size: 80,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'No se encontraron coincidencias',
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                                color: Colors.grey[600],
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Intenta con otros términos de búsqueda',
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                color: Colors.grey[500],
                              ),
                        ),
                      ],
                    ),
                  );
                }

                // ListView con lista compacta
                return ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: filteredDocs.length,
                  itemBuilder: (context, index) {
                    final doc = filteredDocs[index];
                    final data = doc.data() as Map<String, dynamic>;
                    final palabraOrigen = data['palabra_origen'] as String? ?? '';
                    final palabraTraducida =
                        data['palabra_traducida'] as String? ?? '';
                    final imagenUrl = data['imagen_url'] as String? ?? '';
                    final tipo = data['tipo'] as String? ?? 'word';
                    final orden = data['orden'] as int? ?? 1;

                    return Card(
                      margin: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 4),
                      elevation: 1,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        // CircleAvatar con número de orden
                        leading: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircleAvatar(
                              radius: 18,
                              backgroundColor: Colors.blue[700],
                              child: Text(
                                orden.toString(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            // Imagen pequeña
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: SizedBox(
                                width: 50,
                                height: 50,
                                child: UniversalImage(
                                  imageUrl: imagenUrl.isNotEmpty ? imagenUrl : null,
                                  fit: BoxFit.cover, // Para que se vea bien en el cuadro pequeño
                                ),
                              ),
                            ),
                          ],
                        ),
                        // Título: Palabra en inglés
                        title: Text(
                          palabraOrigen,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        // Subtítulo: Traducción + Chip de tipo
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  palabraTraducida,
                                  style: TextStyle(
                                    color: Colors.grey[700],
                                    fontSize: 14,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              // Chip de tipo
                              Chip(
                                label: Text(
                                  tipo == 'word' ? 'Palabra' : 'Oración',
                                  style: const TextStyle(fontSize: 11),
                                ),
                                backgroundColor: tipo == 'word'
                                    ? Colors.blue[100]
                                    : Colors.purple[100],
                                padding: EdgeInsets.zero,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                visualDensity: VisualDensity.compact,
                              ),
                            ],
                          ),
                        ),
                        // Botones: Editar y Eliminar
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit),
                              color: Colors.blue,
                              onPressed: () => _showEditItemDialog(doc.id, data),
                              tooltip: 'Editar',
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete),
                              color: Colors.red,
                              onPressed: () => _deleteItem(doc.id),
                              tooltip: 'Eliminar',
                            ),
                          ],
                        ),
                        // Al tocar el tile también se puede editar
                        onTap: () => _showEditItemDialog(doc.id, data),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('courses')
            .doc(widget.courseId)
            .collection('items')
            .snapshots(),
        builder: (context, snapshot) {
          final totalItems = snapshot.data?.docs.length ?? 0;
          return FloatingActionButton.extended(
            onPressed: () => _showAddItemDialog(totalItems),
            backgroundColor: Colors.blue,
            icon: const Icon(Icons.add),
            label: const Text('Agregar Contenido'),
          );
        },
      ),
    );
  }
}
