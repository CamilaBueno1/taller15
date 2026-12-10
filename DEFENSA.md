# Defensa de CANCHA.

## Cómo se organiza el proyecto

Clean Architecture separa las reglas de la aplicación de los detalles externos. El dominio trabaja con clases de Dart y contratos. Los adaptadores de datos implementan esos contratos y la interfaz llama a los casos de uso. `lib/main.dart` une las implementaciones mediante constructores.

Vertical Slicing organiza primero por funcionalidad. `lib/features/match_list/` contiene la consulta por fecha y `lib/features/match_detail/` contiene la consulta por ID. Ambas funcionalidades tienen tres capas. Domain reúne entidades, reglas, contratos y casos de uso. Data implementa los contratos y lee el JSON. Presentation maneja los widgets y el estado. Comparten el cliente HTTP, la entidad de partido y los estilos que necesitan las dos pantallas.

| Concepto | Función y ubicación |
|---|---|
| Entidad | `FootballMatch` guarda datos del partido independientemente del JSON. La regla del marcador se comparte desde `lib/features/matches/domain/football_match.dart`. |
| Repository | Es el contrato por el que el dominio solicita datos. `MatchListRepository` y `MatchDetailRepository` se declaran junto a los casos de uso. |
| DataSource remoto | Hace la petición y convierte la respuesta. Se encuentra en `lib/features/match_list/data/match_list_data.dart` y `lib/features/match_detail/data/match_detail_data.dart`. |
| Caso de uso | Ejecuta una operación de la aplicación. `GetMatchesByDate` filtra y ordena los partidos del día. `GetMatchDetail` pide el encuentro por ID. Ambos están en `domain/usecases/` de su funcionalidad. |
| Presentación | `HomeScreen` y `DetailScreen` convierten un resultado asíncrono en carga, errores o contenido. Están en `presentation/screens/` de su funcionalidad. |

## De la pantalla al servicio

Dio es el cliente HTTP. En `lib/core/network/dio_client.dart` una sola instancia recibe la URL base, el encabezado `X-Auth-Token` y los tiempos de espera. El token identifica las peticiones de la aplicación ante el proveedor. La conexión y el envío tienen 10 segundos y la recepción 15 segundos. Dio informa las fallas mediante `DioException` y el cliente crea mensajes técnicos acotados. Los registros contienen el método, la ruta y el diagnóstico seguro. `lib/core/network/match_json.dart` valida campos obligatorios y conserva los valores opcionales disponibles.

```dart
final response = await _dio.get<Object?>(path, queryParameters: query);
return decode(response.data);
```

La lista usa `GET /matches` con `dateFrom` y `dateTo`. El detalle usa `GET /matches/{id}` y valida que la respuesta corresponda al ID solicitado.

## Estado, calendario y regreso

En `lib/features/match_list/presentation/screens/home_screen.dart`, `initState` inicia la primera consulta una sola vez al crear el estado. `FutureBuilder` observa el Future guardado y reconstruye su contenido cuando cambia el resultado. Mientras espera se ve el indicador circular. Al terminar se muestra un error, una lista vacía o las competiciones con sus partidos.

```dart
_day = calendarDay(DateTime.now());
_matches = widget.getMatches(_day);
```

`showDatePicker` abre en la fecha consultada. Sus parámetros `firstDate` y `lastDate` delimitan la navegación del año anterior al fin del año siguiente. `selectableDayPredicate` permite seleccionar solo ±30 días inclusivos, tanto en la cuadrícula como en la entrada manual. Si la selección anterior ha caducado, el calendario abre en hoy y mantiene la consulta previa hasta confirmar. Confirmar reemplaza el Future con `setState`. La cancelación devuelve `null` y conserva el mismo Future. `mounted` comprueba que la pantalla siga activa tras cerrar el diálogo.

En `lib/core/utils/match_date_utils.dart` se construyen dos medianoches locales consecutivas y se convierten a UTC. Como `dateTo` es exclusivo, se envía el día posterior al último día UTC cubierto. El caso de uso conserva los partidos dentro del intervalo local. Para mostrar la hora, `lib/core/theme/match_widgets.dart` convierte el inicio con `kickoff.toLocal()`.

`Navigator.push` coloca `DetailScreen` sobre `HomeScreen`. El detalle inicia su consulta por ID en `initState`. Al regresar se retira la ruta superior y la pantalla anterior conserva su fecha y su Future.

## Historias de usuario

- **HU-01.** Al abrir CANCHA. se consultan automáticamente las competiciones disponibles y se agrupan por ID de liga. Se muestra `VS` antes del inicio o si falta un marcador completo.
- **HU-02.** El calendario nativo permite escoger una fecha del rango. Una nueva consulta comienza al confirmar y la cancelación conserva el resultado anterior.
- **HU-03.** Al pulsar una tarjeta se consulta el detalle por ID. Los campos opcionales generan filas únicamente cuando están disponibles o aplican.

La matriz de pruebas y las instrucciones de ejecución están en [README.md](README.md).
