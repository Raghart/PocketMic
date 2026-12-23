# TODO

1. ~~Desarrollar el emisor en Flutter dentro de `app_movil/`: grabar la voz del usuario y transmitirla en streaming por UDP~~.
2. ~~Refactorizar el receptor para recibir audio por UDP y reproducirlo en VB-CABLE~~.
3. Things to implement:
   - ~~Reconexión automática: si se cae el WiFi, la app reintenta sola.~~
   - ~~Al desconectar el receptor por X razon mientras el emisor este conectado, este debera reaccionar e informar de que hubo un problema de conexion~~.
   - ~~Indicador de estado: conectando, transmitiendo, error~~.
   - ~~Servicio en primer plano (foreground service): que el audio siga enviándose con la pantalla apagada o la app en segundo plano. En Android esto es importante para un uso real. (Solve the issue that when the phone blocks (black screen) the APP is not transmiting sound anymore. The behaviour should be similar to Discord call that while blocked, it should appear a notification that the APPs is working. All the logic about button stopping you can discard it for now)~~
   - ~~Métricas simples: latencia o paquetes perdidos. Muestran criterio técnico.~~
   - Cifrado básico del audio (algo valorado si hablas de seguridad).
4. ~~Mejorar el manejo de errores del emisor: qué pasa si el receptor no está, si se cae el WiFi, si se pierden paquetes.~~ 
5. ~~The starting of the streaming of the APP is slow, need to be faster~~.
6. ~~Make the mobile APP emisor more cute~~.
   - Things to rework:
     - ~~Initial Wifi photo at the desconection state~~.
     - ~~Fix the medidor level because the agent thought it was a volumen level time tracker, it should a volume medidor level. Ejm: POOOM, should show big lines~~.
     - ~~Find a receiver button feels kinda redundant. Needs a rework~~.
     - ~~Wifi badge should be a different color to have a more diverse color palette~~.
     - ~~The streaming voice animation should be responding when detecting talk through the APP instead of just a constant boring animation~~.
     - ~~El color de la linea de Quality en la pantalla de conexion deberia ser blanca pero esta en un tono como gris apagado~~.
     - ~~El icono de desconexion tiene un icono plano y poco entendible, necesita otro icono~~.
     - ~~The button to start recording could use some improvements~~.
     - ~~The APP could use some different colors to bring more diversity~~.
     - ~~The APP Icon should be different from the default one when deployed~~.
7. GIF o captura arriba del README, ~~y un diagrama simple del flujo~~.
8. ~~Sección "Quick start" para usuarios: instalar VB-CABLE, el receptor y el APK~~ (~~Schema structure is ready, need to replace the dummy links with the real ones~~).
9. ~~Solución de problemas: firewall en el puerto 5005, AP isolation del router, batería de Samsung~~.
10. ~~Licencia y atribuciones (por ejemplo, animaciones de LottieFiles)~~.
11. ~~Finish updating the READMEs until they are in a proper condition~~.
12. ~~Un instalador o script que coloque el receptor (por ejemplo, un .exe empaquetado con PyInstaller) y lo configure para arrancar con Windows~~.
13. ~~Un APK de release en GitHub Releases~~.
14. ~~A simple CI/CD process~~.