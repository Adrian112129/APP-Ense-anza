# RESUMEN DE APLICACIÓN "BILINGUE" - PARA DIAPOSITIVAS

## 1. ¿QUÉ ES LA APLICACIÓN?

**Nombre**: Bilingue  
**Tipo**: Aplicación educativa móvil  
**Plataforma**: Flutter (Android/iOS)  
**Propósito**: Enseñanza de idiomas mediante tarjetas de aprendizaje (flashcards)

**Características principales**:
- Sistema de roles: Docente y Estudiante
- Los docentes crean cursos con contenido personalizado
- Los estudiantes aprenden mediante tarjetas interactivas
- Sistema de códigos de acceso para unirse a cursos
- Modo interactivo opcional donde los estudiantes escriben respuestas

---

## 2. ¿PARA QUÉ SIRVE?

### Para Docentes:
- Crear y gestionar cursos de idiomas
- Agregar contenido (palabras/oraciones) con imágenes
- Generar códigos de acceso para sus estudiantes
- Organizar contenido mediante ordenamiento automático
- Activar modo interactivo para aprendizaje activo

### Para Estudiantes:
- Unirse a cursos usando códigos de 6 caracteres
- Estudiar mediante flashcards visuales
- Aprender con imágenes y traducciones
- Practicar escribiendo respuestas (modo interactivo)
- Navegar entre tarjetas de forma intuitiva

---

## 3. ESTRUCTURA DE LA APLICACIÓN

### Arquitectura General:
```
Aplicación Flutter
    ↓
Firebase (Backend como Servicio)
    ├── Firebase Auth (Autenticación)
    └── Cloud Firestore (Base de datos)
```

### Estructura de Archivos:
```
lib/
├── main.dart                    # Punto de entrada
├── auth_wrapper.dart            # Router principal (decide qué pantalla mostrar)
├── services/
│   └── auth_service.dart        # Manejo de autenticación y usuarios
├── screens/
│   ├── login_screen.dart        # Inicio de sesión
│   ├── register_screen.dart     # Registro de usuarios
│   ├── teacher_dashboard.dart   # Panel del docente
│   ├── course_content_screen.dart # Gestión de contenido
│   ├── student_dashboard.dart   # Panel del estudiante
│   └── study_screen.dart        # Pantalla de estudio
└── widgets/
    └── universal_image.dart     # Widget para mostrar imágenes
```

---

## 4. ¿CÓMO FUNCIONA? - FLUJO PRINCIPAL

### 4.1. Inicio de la Aplicación
1. La app inicia en `main.dart`
2. Se inicializa Firebase
3. `AuthWrapper` verifica si hay usuario autenticado
4. Si no hay usuario → Muestra pantalla de Login
5. Si hay usuario → Verifica su rol y redirige al dashboard correspondiente

### 4.2. Autenticación de Usuarios
**Registro**:
- Usuario llena formulario (nombre, email, contraseña, rol)
- Si selecciona "Docente": Debe ingresar clave institucional (`PROFE2026`)
- Si selecciona "Estudiante": Solo necesita datos básicos
- Se crea cuenta en Firebase Auth
- Se guarda información adicional en Firestore (rol, nombre, etc.)

**Login**:
- Usuario ingresa email y contraseña
- Firebase Auth verifica credenciales
- Si es correcto, AuthWrapper redirige según el rol

---

## 5. FLUJO DEL DOCENTE

### 5.1. Panel del Docente (TeacherDashboard)
**Funcionalidades**:
- Visualiza todos sus cursos creados
- Lista ordenada por fecha de creación (más recientes primero)
- Muestra código de acceso de cada curso
- Botón flotante para crear nuevo curso

**Crear Curso**:
1. Presiona botón "Crear Curso"
2. Llena formulario:
   - Título del curso
   - Descripción
   - Opción: Activar "Modo Interactivo"
3. Sistema genera automáticamente código de acceso único (6 caracteres: letras y números)
4. Se guarda en Firestore con información del docente
5. El docente recibe el código para compartir con estudiantes

### 5.2. Gestión de Contenido (CourseContentScreen)
**Agregar Contenido**:
1. Docente selecciona un curso de su lista
2. Ve pantalla de gestión de contenido (inicialmente vacía)
3. Presiona "Agregar Contenido"
4. Llena formulario:
   - Tipo: Palabra u Oración
   - Palabra/Oración en el idioma a aprender
   - Traducción
   - URL de imagen (obligatoria para palabras, opcional para oraciones)
5. Puede ver vista previa de la imagen antes de guardar
6. Se guarda en Firestore con un número de orden automático

**Organizar Contenido**:
- **Ordenar**: Opción para ordenar todo el contenido por:
  - Alfabético (A-Z)
  - Longitud (de cortas a largas)
  - Tipo (palabras primero, luego oraciones)
- **Editar**: Puede modificar cualquier campo de cualquier contenido
- **Eliminar**: Puede eliminar contenido con confirmación
- **Buscar**: Campo de búsqueda para filtrar contenido

**Sistema de Ordenamiento**:
- Cada contenido tiene un campo `orden` (número)
- Al ordenar masivamente, se actualizan todos los números de orden
- Esto permite que los estudiantes vean el contenido en el orden que el docente prefiera

---

## 6. FLUJO DEL ESTUDIANTE

### 6.1. Panel del Estudiante (StudentDashboard)
**Estado Inicial (sin cursos)**:
- Pantalla de bienvenida
- Mensaje explicativo
- Botón grande "Unirse a una Clase"

**Unirse a Curso**:
1. Presiona "Unirse a una Clase"
2. Ingresa código de acceso de 6 caracteres (recibido del docente)
3. Sistema busca curso con ese código en Firestore
4. Validaciones:
   - Verifica que el código exista
   - Verifica que no esté ya inscrito
5. Si todo es correcto: Agrega el curso a su lista de cursos inscritos
6. La lista se actualiza automáticamente

**Visualización de Cursos**:
- Ve lista de todos los cursos a los que se ha unido
- Cada curso muestra título y descripción
- Al tocar un curso, inicia el modo de estudio

### 6.2. Modo de Estudio (StudyScreen)
**Lectura de Configuración**:
- Primero lee si el curso tiene "Modo Interactivo" activado
- Luego carga todo el contenido ordenado según el campo `orden`

**Dos Modos de Estudio**:

**Modo Normal (No Interactivo)**:
- Muestra tarjeta grande con imagen (si existe) y palabra/oración
- Al tocar la tarjeta: Se revela la traducción
- Cambio visual: Fondo cambia de blanco a verde al revelar
- Navegación: Botones anterior/siguiente para cambiar de tarjeta
- Indicador: Muestra "1 / 5" (tarjeta actual / total)

**Modo Interactivo**:
- Muestra imagen (si es palabra) o solo traducción (si es oración)
- Campo de texto para escribir la respuesta
- Botones:
  - **"Comprobar"**: Verifica si la respuesta es correcta
  - **"No sé"**: Revela la respuesta automáticamente
- Feedback visual:
  - Si es correcta: Mensaje de éxito "¡Excelente! 🎉"
  - Si es incorrecta: Mensaje "Inténtalo de nuevo"
  - Si presiona "No sé": Muestra la respuesta con animación

**Navegación**:
- Botones de flecha para avanzar/retroceder
- Indicador de progreso muestra posición actual
- El índice se mantiene durante toda la sesión

---

## 7. BASE DE DATOS (FIRESTORE)

### 7.1. Colección: `users`
**Qué guarda**: Información de cada usuario  
**Campos**:
- `uid`: ID único del usuario (de Firebase Auth)
- `email`: Correo electrónico
- `nombre`: Nombre completo
- `rol`: "docente" o "estudiante"
- `cursos_inscritos`: Array de IDs de cursos (solo para estudiantes)

**Uso**: Identificar usuarios y sus roles, listar cursos del estudiante

### 7.2. Colección: `courses`
**Qué guarda**: Cada curso creado por un docente  
**Campos**:
- `titulo`: Nombre del curso
- `descripcion`: Descripción del curso
- `codigo_acceso`: Código único de 6 caracteres
- `docente_uid`: ID del docente creador
- `es_interactivo`: true/false (modo interactivo activado)
- `fecha_creacion`: Timestamp de creación

**Uso**: Listar cursos del docente, buscar curso por código, verificar configuración

### 7.3. Sub-colección: `courses/{courseId}/items`
**Qué guarda**: Contenido educativo de cada curso  
**Campos**:
- `palabra_origen`: Palabra/oración en el idioma a aprender
- `palabra_traducida`: Traducción
- `imagen_url`: URL de la imagen (de internet)
- `tipo`: "word" (palabra) o "sentence" (oración)
- `orden`: Número para ordenar el contenido
- `fecha_creacion`: Timestamp

**Uso**: Mostrar tarjetas de estudio, gestionar contenido

---

## 8. TECNOLOGÍAS UTILIZADAS

### Frontend:
- **Flutter**: Framework de desarrollo móvil multiplataforma
- **Dart**: Lenguaje de programación

### Backend (Firebase):
- **Firebase Auth**: Autenticación de usuarios (email/contraseña)
- **Cloud Firestore**: Base de datos NoSQL en tiempo real

### Gestión de Estado:
- **Provider**: Patrón para compartir estado entre pantallas

### Librerías Adicionales:
- **cached_network_image**: Para cargar y cachear imágenes
- **any_link_preview**: Para extraer imágenes de URLs de páginas web

---

## 9. CARACTERÍSTICAS TÉCNICAS IMPORTANTES

### 9.1. Actualización en Tiempo Real
- Usa `StreamBuilder` de Flutter para escuchar cambios en Firestore
- Cuando un docente agrega contenido, los estudiantes pueden verlo automáticamente
- No requiere refrescar manualmente

### 9.2. Sistema de Imágenes Inteligente
- Si la URL termina en `.jpg`, `.png`, etc. → Carga directa (rápido)
- Si es una URL de página web → Extrae imagen de la página
- Si falla → Muestra icono de error
- Cache automático para cargas rápidas

### 9.3. Sistema de Ordenamiento Masivo
- Permite reorganizar todo el contenido de una vez
- Actualiza múltiples documentos eficientemente
- Mantiene el orden personalizado que el docente prefiera

### 9.4. Validación de Clave Institucional
- Solo docentes pueden crear cursos
- Requiere clave `PROFE2026` al registrarse como docente
- Previene que estudiantes creen contenido

---

## 10. FLUJO COMPLETO: CASO DE USO

### Escenario: Docente enseña inglés a estudiantes

**Paso 1 - Docente se registra**:
1. Abre la app
2. Va a "Registrarse"
3. Llena formulario con rol "Docente"
4. Ingresa clave institucional `PROFE2026`
5. Se crea su cuenta

**Paso 2 - Docente crea curso**:
1. En su panel, presiona "Crear Curso"
2. Título: "Inglés Básico - Frutas"
3. Descripción: "Aprende nombres de frutas en inglés"
4. Activa "Modo Interactivo"
5. Recibe código: "ABC123"

**Paso 3 - Docente agrega contenido**:
1. Selecciona el curso creado
2. Agrega contenido:
   - Palabra: "Apple" / Traducción: "Manzana" / URL imagen
   - Palabra: "Banana" / Traducción: "Plátano" / URL imagen
   - (Continúa agregando...)
3. Ordena alfabéticamente todos los items
4. Comparte código "ABC123" con estudiantes

**Paso 4 - Estudiante se une al curso**:
1. Estudiante se registra (rol "Estudiante")
2. En su panel, presiona "Unirse a Clase"
3. Ingresa código "ABC123"
4. El curso aparece en su lista

**Paso 5 - Estudiante estudia**:
1. Toca el curso "Inglés Básico - Frutas"
2. Ve primera tarjeta: Imagen de manzana
3. Escribe "Apple" en el campo de texto
4. Presiona "Comprobar"
5. Ve mensaje "¡Excelente! 🎉"
6. Avanza a siguiente tarjeta con botón
7. Continúa estudiando todas las tarjetas

---

## 11. DIFERENCIAS CLAVE: MODO NORMAL VS. INTERACTIVO

### Modo Normal (No Interactivo):
- **Funcionamiento**: Toca para revelar
- **Visualización**: Imagen visible, palabra oculta inicialmente
- **Interacción**: Solo tocar
- **Feedback**: Cambio de color al revelar
- **Uso**: Aprendizaje pasivo, memorización visual

### Modo Interactivo:
- **Funcionamiento**: Escribir respuesta antes de revelar
- **Visualización**: Imagen y traducción siempre visibles
- **Interacción**: Escribir, comprobar, o pedir ayuda
- **Feedback**: Mensajes de éxito/error, animaciones
- **Uso**: Aprendizaje activo, práctica de escritura

---

## 12. VENTAJAS DEL DISEÑO ACTUAL

1. **Simplicidad**: Arquitectura clara y fácil de entender
2. **Tiempo Real**: Actualización automática sin refrescar
3. **Flexibilidad**: Los docentes tienen control total del contenido
4. **Escalabilidad**: Firestore maneja crecimiento de datos
5. **UX Intuitiva**: Interfaz clara para ambos roles
6. **Modo Interactivo**: Opción para diferentes estilos de aprendizaje
7. **Sin Backend Propio**: Firebase elimina complejidad de servidor
8. **Multiplataforma**: Flutter permite Android e iOS

---

## 13. RESUMEN EJECUTIVO

**Bilingue** es una aplicación educativa móvil que conecta docentes y estudiantes para el aprendizaje de idiomas mediante flashcards. Los docentes crean cursos con contenido personalizado y generan códigos de acceso. Los estudiantes se unen a cursos usando estos códigos y estudian mediante tarjetas visuales e interactivas. La aplicación utiliza Firebase como backend, lo que permite actualización en tiempo real y elimina la necesidad de un servidor propio. Incluye características avanzadas como modo interactivo, ordenamiento de contenido, y manejo inteligente de imágenes desde URLs externas.

---

**Tecnología Principal**: Flutter + Firebase  
**Modelo**: Data-Driven (contenido generado por docentes)  
**Roles**: Docente (creador) y Estudiante (aprendiz)  
**Objetivo**: Facilitar enseñanza y aprendizaje de idiomas de forma interactiva y visual

