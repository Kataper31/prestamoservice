# Préstamo Rápido

Aplicación de gestión de clientes, préstamos, cuotas, cobros y garantías.
Universidad Señor de Sipán · Taller de Desarrollo de Aplicaciones Móviles.

## Componentes de la entrega

| Ruta | Función |
| --- | --- |
| prestamorapido_app/ | Cliente Flutter y Dart con integración Kotlin para ubicación |
| prestamoservice/ | API REST en Java 21 y Spring Boot con Maven |
| base_datos/esquema_base_datos.sql | Estructura de las siete tablas PostgreSQL, sin datos |

La implementación documentada corresponde a Flutter con integración nativa. El código Kotlin de ubicación forma parte del cliente Flutter. Esta entrega no incluye clientes independientes en Android nativo ni React Native.

## Ejecución local

1. En pgAdmin 4 crear la base vacía `prestamo_rapido` con un propietario autorizado. El esquema se puede inicializar con Hibernate al arrancar el servidor o mediante el SQL incluido, exportado para PostgreSQL 19. Ejecutar el script solo sobre una base vacía.
2. Abrir `prestamoservice/pom.xml` en IntelliJ IDEA y seleccionar JDK 21. Crear una configuración Application para `com.flores.prestamoservice.PrestamoserviceApplication`.
3. Configurar en el entorno local `DB_NAME=prestamo_rapido`, `DB_USER`, `DB_PASSWORD`, `ADMIN_EMAIL`, `ADMIN_PASSWORD` y `JWT_SECRET`. Evitar que una variable DB_URL anterior cambie el destino. Mantener los valores privados fuera del repositorio.
4. Ejecutar Run y comprobar en Postman que `GET http://localhost:8080/salud` devuelve 200. Verificar las siete tablas en pgAdmin.
5. Abrir `prestamorapido_app` en Android Studio y ejecutar `flutter pub get`. Conectar el teléfono autorizado por USB, comprobarlo con `adb devices` y ejecutar `adb reverse tcp:8080 tcp:8080`.
6. Ejecutar `flutter run --dart-define=API_URL=http://127.0.0.1:8080` desde la carpeta del cliente con el servidor activo.

## Prueba funcional

Usar una cuenta ficticia. Registrar un cliente y comprobar que aparezca en el listado. En Postman, consultar `GET /prestamos` sin autorización debe devolver 401. No publicar datos de clientes, contraseñas ni tokens.

## Material de apoyo

- `INSTRUCCIONES.txt` incluye la configuración local y la conexión USB.
- `postman/` contiene la colección de 36 operaciones y una plantilla de entorno sin credenciales. Importar ambos JSON y completar las variables privadas solo en Postman. Ejecutar las solicitudes individualmente sobre datos de ensayo.
- Para ejecutar las pruebas del cliente usar `flutter test` en prestamorapido_app. Para el backend usar `mvn test` en prestamoservice con Java 21 y Maven.
