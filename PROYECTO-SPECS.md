# ESPECIFICACIONES DEL PROYECTO: APP EDUCATIVA "LINGUA-MASTER"

## 1. VISIÓN GENERAL
Aplicación móvil en Flutter para la enseñanza de idiomas .
- **Modelo:** Data-Driven (El contenido lo genera el docente).
- **Plataforma:** Android (APK).


## 2. ROLES DE USUARIO
1. **Docente:**
   - Puede crear cursos nuevos.
   - Genera códigos de acceso para sus alumnos.
   - Agrega contenido (Tarjetas) a sus cursos.
   - **SEGURIDAD:** Para registrarse como docente, el usuario DEBE ingresar una "Clave Maestra" (ej: `PROFE-MASTER-2026`).

2. **Estudiante:**
   - Puede unirse a cursos existentes usando un código de 6 caracteres.
   - Visualiza el contenido en modo "Tarjetas" (Flashcards).
   - No puede editar ni borrar nada.

## 3. STACK TECNOLÓGICO
- **Frontend:** Flutter (Dart).
- **Backend:** Firebase (BaaS).
- **Autenticación:** Firebase Auth (Email & Password).
- **Base de Datos:** Cloud Firestore.
- **Imágenes:** URLs externas (NO usar Firebase Storage por restricciones de cuenta). El docente pegará links de imágenes de Google/Internet.
- **Librerías Clave:**
  - `firebase_core`, `firebase_auth`, `cloud_firestore`
  - `provider` (Gestión de estado simple)
  - `cached_network_image` (Para mostrar las imágenes de las URLs sin lag)

## 4. ESTRUCTURA DE BASE DE DATOS (FIRESTORE)

### Colección: `users`
Documento por cada usuario registrado.
- `uid` (String): ID de Auth.
- `email` (String)
- `nombre` (String)
- `rol` (String): Valores posibles: "docente" o "estudiante".
- `cursos_inscritos` (List<String>): Array de IDs de cursos (Solo útil para estudiantes).

### Colección: `courses`
Documento por cada curso creado.
- `id` (String): Auto-generado.
- `titulo` (String): Ej: "Inglés Básico 1".
- `descripcion` (String)
- `codigo_acceso` (String): Código único de 6 caracteres alfanuméricos (Ej: "X9J-2KL").
- `docente_uid` (String): ID del creador (para permisos).
- `fecha_creacion` (Timestamp)

### Sub-colección: `items`
Ruta: `courses/{course_id}/items/{item_id}`
Contenido educativo del curso.
- `id` (String): Auto-generado.
- `palabra_origen` (String): Ej: "Apple".
- `palabra_traducida` (String): Ej: "Manzana".
- `imagen_url` (String): URL de internet pegada por el docente.
- `orden` (Int): Para ordenar la lista (opcional, timestamp por defecto).

## 5. REQUERIMIENTOS FUNCIONALES POR PANTALLA

### A. Auth Flow
- **RegisterScreen:**
  - Formulario: Nombre, Email, Password, Dropdown Rol.
  - **Lógica:** Si selecciona Rol "Docente", mostrar TextField "Clave Institucional". Validar contra constante local.
- **LoginScreen:** Email y Password.
- **AuthWrapper:** Widget raíz que decide a dónde enviar al usuario según su `rol` en Firestore.

### B. Teacher Flow (Docente)
- **TeacherDashboard:**
  - Lista de cursos creados (Query: `courses` donde `docente_uid == my_uid`).
  - FAB (+) para crear curso -> Genera código aleatorio -> Guarda en Firestore.
  - Muestra el CÓDIGO DE ACCESO en la tarjeta del curso.
- **CourseContentScreen:**
  - Lista de items del curso.
  - Botón "Agregar Tarjeta".
  - **Formulario de Item:**
    - TextField: Palabra Inglés.
    - TextField: Traducción.
    - TextField: URL de Imagen.
    - Botón "Ver Preview" (Muestra la imagen pequeña para validar link).
    - Botón Guardar.

### C. Student Flow (Estudiante)
- **StudentDashboard:**
  - Si `cursos_inscritos` está vacío: Botón grande "Unirse a Clase".
  - Dialog "Ingresar Código": Busca curso por `codigo_acceso`. Si existe, agrega el ID al array del usuario.
  - Lista de cursos inscritos.
- **StudyModeScreen:**
  - `PageView` ocupando toda la pantalla.
  - Tarjeta Central: Muestra Imagen (usando `CachedNetworkImage`) y Palabra Origen.
  - Al hacer Tap: Muestra Traducción.

## 6. UI/UX GUIDELINES
- Diseño limpio usando Material 3.
- Colores diferenciados: Azul para Docente, Verde para Estudiante (opcional).
- Manejo de Errores: Mostrar `SnackBar` si falla el login o si el código del curso no existe.