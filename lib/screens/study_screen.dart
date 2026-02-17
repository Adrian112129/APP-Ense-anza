import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../widgets/universal_image.dart';

class StudyScreen extends StatefulWidget {
  final String courseId;
  final String courseTitle;

  const StudyScreen({
    super.key,
    required this.courseId,
    required this.courseTitle,
  });

  @override
  State<StudyScreen> createState() => _StudyScreenState();
}

class _StudyScreenState extends State<StudyScreen> {
  int _currentIndex = 0; // Solo guardamos en qué número vamos

  void _nextCard(int total) {
    if (_currentIndex < total - 1) {
      setState(() {
        _currentIndex++;
      });
    }
  }

  void _prevCard() {
    if (_currentIndex > 0) {
      setState(() {
        _currentIndex--;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.courseTitle),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<DocumentSnapshot>(
        // Leer configuración del curso primero
        stream: FirebaseFirestore.instance
            .collection('courses')
            .doc(widget.courseId)
            .snapshots(),
        builder: (context, courseSnapshot) {
          if (courseSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!courseSnapshot.hasData || !courseSnapshot.data!.exists) {
            return const Center(child: Text("Curso no encontrado."));
          }

          final courseData = courseSnapshot.data!.data() as Map<String, dynamic>;
          final esInteractivo = courseData['es_interactivo'] as bool? ?? false;

          // Ahora leer los items del curso
          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('courses')
                .doc(widget.courseId)
                .collection('items')
                .orderBy('orden', descending: false)
                .snapshots(),
            builder: (context, snapshot) {
              // 1. ESTADO DE CARGA
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              // 2. ESTADO SIN DATOS
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Center(child: Text("No hay contenido aún."));
              }

              final docs = snapshot.data!.docs;
              final totalItems = docs.length;

              // Asegurarnos de que el índice no se salga de rango si borran tarjetas
              if (_currentIndex >= totalItems) _currentIndex = 0;

              // 3. OBTENER LOS DATOS DE LA TARJETA ACTUAL
              final currentDoc = docs[_currentIndex];
              final data = currentDoc.data() as Map<String, dynamic>;

              return Column(
                children: [
                  // ÁREA DE LA TARJETA
                  Expanded(
                    child: Center(
                      child: StudyCard(
                        key: ValueKey(
                            '${currentDoc.id}_$_currentIndex'), // Key única que cambia con índice
                        imageUrl: data['imagen_url'] ?? '',
                        word: data['palabra_origen'] ?? '',
                        translation: data['palabra_traducida'] ?? '',
                        esInteractivo: esInteractivo, // Pasar configuración
                      ),
                    ),
                  ),

                  // ÁREA DE CONTROLES (FLECHAS)
                  Container(
                    padding: const EdgeInsets.all(20),
                    color: Colors.green[50],
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Botón ATRÁS
                        IconButton(
                          onPressed: _currentIndex > 0 ? _prevCard : null,
                          icon: const Icon(Icons.arrow_back_ios),
                          color: _currentIndex > 0 ? Colors.green[800] : Colors.grey,
                          iconSize: 32,
                        ),

                        // INDICADOR (1 / 5)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 10),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.green.withOpacity(0.3)),
                          ),
                          child: Text(
                            "${_currentIndex + 1} / $totalItems",
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.green[800],
                            ),
                          ),
                        ),

                        // Botón SIGUIENTE
                        IconButton(
                          onPressed: _currentIndex < totalItems - 1
                              ? () => _nextCard(totalItems)
                              : null,
                          icon: const Icon(Icons.arrow_forward_ios),
                          color: _currentIndex < totalItems - 1
                              ? Colors.green[800]
                              : Colors.grey,
                          iconSize: 32,
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

// TARJETA INDIVIDUAL (LIMPIA)
class StudyCard extends StatefulWidget {
  final String imageUrl;
  final String word;
  final String translation;
  final bool esInteractivo;

  const StudyCard({
    super.key,
    required this.imageUrl,
    required this.word,
    required this.translation,
    required this.esInteractivo,
  });

  @override
  State<StudyCard> createState() => _StudyCardState();
}

class _StudyCardState extends State<StudyCard> {
  bool isRevealed = false;
  final TextEditingController _inputController = TextEditingController();
  String? _validationMessage;
  bool _isCorrect = false;
  bool _isAnswered = false;

  @override
  void initState() {
    super.initState();
    _resetInteractiveState();
  }

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  void _resetInteractiveState() {
    _inputController.clear();
    _validationMessage = null;
    _isCorrect = false;
    _isAnswered = false;
    isRevealed = false;
  }

  void _checkAnswer() {
    final userInput = _inputController.text.trim();
    final correctAnswer = widget.word.trim();

    if (userInput.isEmpty) {
      setState(() {
        _validationMessage = 'Por favor escribe una respuesta';
      });
      return;
    }

    if (userInput.toLowerCase() == correctAnswer.toLowerCase()) {
      setState(() {
        _isCorrect = true;
        _isAnswered = true;
        isRevealed = true;
        _validationMessage = null;
      });
    } else {
      setState(() {
        _isCorrect = false;
        _isAnswered = false;
        _validationMessage = 'Inténtalo de nuevo';
      });
    }
  }

  void _showAnswer() {
    setState(() {
      isRevealed = true;
      _isAnswered = true;
      _validationMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasImage = widget.imageUrl.isNotEmpty && widget.imageUrl.trim().isNotEmpty;

    // MODO INTERACTIVO
    if (widget.esInteractivo) {
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: hasImage
            ? Column(
                // CON IMAGEN (Palabra)
                children: [
                  // IMAGEN (siempre visible)
                  Expanded(
                    flex: 3,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(24),
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(24),
                        ),
                        child: UniversalImage(
                          imageUrl: widget.imageUrl,
                          fit: BoxFit.contain, // Preservar configuración actual
                        ),
                      ),
                    ),
                  ),
                  // TRADUCCIÓN (siempre visible)
                  Container(
                    padding: const EdgeInsets.all(16),
                    color: Colors.blue[50],
                    width: double.infinity,
                    child: Text(
                      widget.translation.toUpperCase(),
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue[900],
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  // ÁREA DE INPUT Y BOTONES - DISEÑO LIMPIO Y CENTRADO
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 32,
                    ),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(
                        bottom: Radius.circular(24),
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Si ya respondió correctamente, mostrar solo el mensaje de éxito
                        if (_isAnswered && _isCorrect)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 500),
                            curve: Curves.easeOutBack,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 32,
                              vertical: 32,
                            ),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.green[400]!,
                                  Colors.green[600]!,
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.green.withOpacity(0.4),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Icono de éxito
                                Icon(
                                  Icons.celebration_rounded,
                                  color: Colors.white,
                                  size: 56,
                                ),
                                const SizedBox(height: 16),
                                // Mensaje motivador
                                Text(
                                  '¡Excelente! 🎉',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                // Palabra correcta
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 24,
                                    vertical: 16,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.2),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    widget.word.toUpperCase(),
                                    style: const TextStyle(
                                      fontSize: 28,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                      letterSpacing: 1.2,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          // Si no ha respondido o respondió mal, mostrar input y botones
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // TextField para escribir
                              SizedBox(
                                width: double.infinity,
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 300),
                                  child: TextField(
                                    controller: _inputController,
                                    enabled: !_isAnswered,
                                    decoration: InputDecoration(
                                      labelText: 'Escribe la palabra en Inglés',
                                      hintText: 'Escribe aquí...',
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide(
                                          color: _isAnswered
                                              ? Colors.orange
                                              : Colors.grey[400]!,
                                          width: 2,
                                        ),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide(
                                          color: Colors.grey[400]!,
                                          width: 2,
                                        ),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide(
                                          color: Colors.green[600]!,
                                          width: 2,
                                        ),
                                      ),
                                      filled: true,
                                      fillColor: _isAnswered
                                          ? Colors.orange[50]
                                          : Colors.grey[50],
                                      suffixIcon: _isAnswered
                                          ? Container(
                                              margin: const EdgeInsets.all(8),
                                              decoration: BoxDecoration(
                                                color: Colors.orange,
                                                shape: BoxShape.circle,
                                              ),
                                              child: const Icon(
                                                Icons.visibility_rounded,
                                                color: Colors.white,
                                                size: 20,
                                              ),
                                            )
                                          : null,
                                    ),
                                    textCapitalization:
                                        TextCapitalization.none,
                                    style: TextStyle(
                                      fontSize: 18,
                                      color: _isAnswered
                                          ? Colors.orange[900]
                                          : Colors.black87,
                                      fontWeight: _isAnswered
                                          ? FontWeight.w600
                                          : FontWeight.normal,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              // Mensaje de validación (solo errores)
                              if (_validationMessage != null && !_isAnswered)
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 300),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.red[50],
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: Colors.red[300]!,
                                      width: 2,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.close_rounded,
                                        color: Colors.red[700],
                                        size: 20,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        _validationMessage!,
                                        style: TextStyle(
                                          color: Colors.red[700],
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              // Palabra revelada (solo si presionó "No sé")
                              if (isRevealed && !_isCorrect)
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 500),
                                  curve: Curves.easeOutBack,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 24,
                                    vertical: 20,
                                  ),
                                  margin: const EdgeInsets.only(top: 16),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Colors.orange[300]!,
                                        Colors.orange[500]!,
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.orange.withOpacity(0.4),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.lightbulb_outline_rounded,
                                        color: Colors.white,
                                        size: 40,
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        'Aquí está la respuesta',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 20,
                                          vertical: 12,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withOpacity(0.2),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          widget.word.toUpperCase(),
                                          style: const TextStyle(
                                            fontSize: 24,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                            letterSpacing: 1.2,
                                          ),
                                          textAlign: TextAlign.center,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              // Botones (solo si no ha respondido correctamente)
                              if (!_isAnswered || !_isCorrect) ...[
                                const SizedBox(height: 24),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
                                  children: [
                                    // Botón Comprobar
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        onPressed: _isAnswered
                                            ? null
                                            : _checkAnswer,
                                        icon: const Icon(Icons.check),
                                        label: const Text('Comprobar'),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.green,
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 20,
                                            vertical: 14,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          elevation: 4,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    // Botón Ver Respuesta
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed:
                                            _isAnswered ? null : _showAnswer,
                                        icon: const Icon(Icons.visibility),
                                        label: const Text('No sé'),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: Colors.orange[700],
                                          side: BorderSide(
                                            color: Colors.orange[700]!,
                                            width: 2,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 20,
                                            vertical: 14,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                      ],
                    ),
                  ),
                ],
              )
            : Container(
                // SIN IMAGEN (Oración) - DISEÑO LIMPIO Y CENTRADO
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 40,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Traducción (siempre visible)
                    Container(
                      padding: const EdgeInsets.all(20),
                      margin: const EdgeInsets.only(bottom: 32),
                      decoration: BoxDecoration(
                        color: Colors.blue[50],
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        widget.translation.toUpperCase(),
                        style: TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue[900],
                          height: 1.2,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    // Si ya respondió correctamente, mostrar solo el mensaje de éxito
                    if (_isAnswered && _isCorrect)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 500),
                        curve: Curves.easeOutBack,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 32,
                          vertical: 32,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.green[400]!,
                              Colors.green[600]!,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.green.withOpacity(0.4),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // Icono de éxito
                            Icon(
                              Icons.celebration_rounded,
                              color: Colors.white,
                              size: 56,
                            ),
                            const SizedBox(height: 16),
                            // Mensaje motivador
                            Text(
                              '¡Excelente! 🎉',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 16),
                            // Oración correcta
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 16,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                widget.word,
                                style: const TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                  height: 1.2,
                                  letterSpacing: 0.5,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      // Si no ha respondido o respondió mal, mostrar input y botones
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // TextField
                          SizedBox(
                            width: double.infinity,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              child: TextField(
                                controller: _inputController,
                                enabled: !_isAnswered,
                                decoration: InputDecoration(
                                  labelText: 'Escribe la oración en Inglés',
                                  hintText: 'Escribe aquí...',
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: _isAnswered
                                          ? Colors.orange
                                          : Colors.grey[400]!,
                                      width: 2,
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: Colors.grey[400]!,
                                      width: 2,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    borderSide: BorderSide(
                                      color: Colors.green[600]!,
                                      width: 2,
                                    ),
                                  ),
                                  filled: true,
                                  fillColor: _isAnswered
                                      ? Colors.orange[50]
                                      : Colors.grey[50],
                                  suffixIcon: _isAnswered
                                      ? Container(
                                          margin: const EdgeInsets.all(8),
                                          decoration: BoxDecoration(
                                            color: Colors.orange,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.visibility_rounded,
                                            color: Colors.white,
                                            size: 20,
                                          ),
                                        )
                                      : null,
                                ),
                                textCapitalization:
                                    TextCapitalization.sentences,
                                maxLines: 3,
                                style: TextStyle(
                                  fontSize: 18,
                                  color: _isAnswered
                                      ? Colors.orange[900]
                                      : Colors.black87,
                                  fontWeight: _isAnswered
                                      ? FontWeight.w600
                                      : FontWeight.normal,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          // Mensaje de validación (solo errores)
                          if (_validationMessage != null && !_isAnswered)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.red[50],
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: Colors.red[300]!,
                                  width: 2,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.close_rounded,
                                    color: Colors.red[700],
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    _validationMessage!,
                                    style: TextStyle(
                                      color: Colors.red[700],
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          // Oración revelada (solo si presionó "No sé")
                          if (isRevealed && !_isCorrect)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 500),
                              curve: Curves.easeOutBack,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 20,
                              ),
                              margin: const EdgeInsets.only(top: 16),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    Colors.orange[300]!,
                                    Colors.orange[500]!,
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.orange.withOpacity(0.4),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.lightbulb_outline_rounded,
                                    color: Colors.white,
                                    size: 40,
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    'Aquí está la respuesta',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      widget.word,
                                      style: const TextStyle(
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                        height: 1.2,
                                        letterSpacing: 0.5,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          // Botones (solo si no ha respondido correctamente)
                          if (!_isAnswered || !_isCorrect) ...[
                            const SizedBox(height: 24),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                // Botón Comprobar
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed:
                                        _isAnswered ? null : _checkAnswer,
                                    icon: const Icon(Icons.check),
                                    label: const Text('Comprobar'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.green,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 20,
                                        vertical: 14,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      elevation: 4,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                // Botón Ver Respuesta
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed:
                                        _isAnswered ? null : _showAnswer,
                                    icon: const Icon(Icons.visibility),
                                    label: const Text('No sé'),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: Colors.orange[700],
                                      side: BorderSide(
                                        color: Colors.orange[700]!,
                                        width: 2,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 20,
                                        vertical: 14,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                  ],
                ),
              ),
      );
    }

    // MODO NORMAL (no interactivo) - Diseño clásico
    return GestureDetector(
      onTap: () {
        setState(() {
          isRevealed = !isRevealed;
        });
      },
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 15,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: hasImage
            ? Column(
                // CASO 2: CON IMAGEN (Palabra) - División 60% imagen / 40% texto
                children: [
                  // IMAGEN
                  Expanded(
                    flex: 3,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.grey[100], // Fondo neutro
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(24),
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(24),
                        ),
                        child: UniversalImage(
                          imageUrl: widget.imageUrl,
                          fit: BoxFit.contain, // Ver imagen completa sin recortes
                        ),
                      ),
                    ),
                  ),
                  // TEXTO
                  Expanded(
                    flex: 2,
                    child: Container(
                      decoration: BoxDecoration(
                        color: isRevealed ? Colors.green : Colors.white,
                        borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(24),
                        ),
                      ),
                      width: double.infinity,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            isRevealed
                                ? widget.translation.toUpperCase()
                                : widget.word.toUpperCase(),
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: isRevealed ? Colors.white : Colors.black87,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            isRevealed ? "¡Correcto!" : "Toca para traducir",
                            style: TextStyle(
                              fontSize: 14,
                              color: isRevealed ? Colors.white70 : Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              )
            : Container(
                // CASO 1: SIN IMAGEN (Oración) - Texto ocupa toda la tarjeta
                decoration: BoxDecoration(
                  color: isRevealed ? Colors.green : Colors.white,
                  borderRadius: BorderRadius.circular(24),
                ),
                width: double.infinity,
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      isRevealed
                          ? widget.translation.toUpperCase()
                          : widget.word.toUpperCase(),
                      style: TextStyle(
                        fontSize: 48, // Fuente más grande para oraciones
                        fontWeight: FontWeight.bold,
                        color: isRevealed ? Colors.white : Colors.black87,
                        height: 1.2,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      isRevealed ? "¡Correcto!" : "Toca para traducir",
                      style: TextStyle(
                        fontSize: 16,
                        color: isRevealed ? Colors.white70 : Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}