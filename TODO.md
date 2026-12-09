# TODO

1. ~~Desarrollar el emisor en Flutter dentro de `app_movil/`: grabar la voz del usuario y transmitirla en streaming por UDP~~.
2. ~~Refactorizar el receptor para recibir audio por UDP y reproducirlo en VB-CABLE~~.
3. Things to implement:
   - ~~Reconexión automática: si se cae el WiFi, la app reintenta sola.~~
   - ~~Al desconectar el receptor por X razon mientras el emisor este conectado, este debera reaccionar e informar de que hubo un problema de conexion~~.
   - ~~Indicador de estado: conectando, transmitiendo, error~~.
   - Silenciar (mute): un botón para pausar el envío sin desconectar.
   - Métricas simples: latencia o paquetes perdidos. Muestran criterio técnico.
   - Servicio en primer plano (foreground service): que el audio siga enviándose con la pantalla apagada o la app en segundo plano. En Android esto es importante para un uso real.
   - Cifrado básico del audio (algo valorado si hablas de seguridad).
   - Arregla el bug que cuando el tlf se bloquea, se interrumpe la transmision de archivos del emisor al receptor, deberia seguir funcionando hasta que se pause nuevamente el telefono o al menos impedir que se bloquee el tlf mientras esta activa la APP.
4. Mejorar el manejo de errores del emisor: qué pasa si el receptor no está, si se cae el WiFi, si se pierden paquetes. 
5. Make the mobile APP emisor more cute.