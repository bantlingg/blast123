# Архитектура системы анализа фрагментации горной массы

## 1. Назначение системы

Система предназначена для анализа фрагментации горной массы после буровзрывных работ (БВР).

**Участники процесса:**
- **Взрывник (Blasting Engineer)** — загружает BlastPassport до взрыва.
- **Маркшейдер (Mine Surveyor)** — после взрыва снимает развал стереокамерой и загружает MediaAsset.
- **Admin** — управляет пользователями, организациями, Mine, BlastSite.

**Ключевые результаты:**
- P20, P50, P80 (метрические, мм);
- гистограмма размеров фрагментов;
- кумулятивная кривая прохождения (Rosin-Rammler);
- сравнение фактического P80 с целевым P80 из BlastPassport;
- PDF / XLSX / CSV отчёты;
- рекомендации по корректировке параметров БВР.

---

## 2. Архитектура — обзор

```
Flutter Field App  /  React Admin (Web)
          |
          v
    Go Backend API
          |
          +---> PostgreSQL + PostGIS
          +---> MinIO (object storage)
          +---> Redis + Celery (task queue, MVP)
                      |
                      v
           Python Processing Workers
                      |
                      v
           ML Inference Service (Python)
                      |
                      v
           YOLOv8-seg → ONNX / TensorRT
```

**Разделение ответственности:**
- **Go Backend API** — бизнес-логика, RBAC, API, metadata, jobs.
- **Python Workers** — тяжёлая асинхронная обработка (OCR, геометрия, отчёты).
- **ML Inference Service** — только inference (segmentation). GPU-bound, масштабируется отдельно.

---

## 3. Frontend

### Flutter Field App (основной)

Для маркшейдеров и взрывников на промышленных Android-планшетах.

**Функции:**
- авторизация;
- выбор Mine / BlastSite;
- создание BlastEvent;
- загрузка / ручной ввод BlastPassport;
- захват и загрузка MediaAsset (стереокамера через USB/Bluetooth);
- offline-очередь синхронизации;
- просмотр статуса ProcessingJob;
- просмотр и выгрузка Report.

**Стек:**
- `dio` — HTTP клиент;
- `go_router` — навигация;
- `riverpod` — state management;
- `drift` — локальная SQLite БД (офлайн-очередь);
- `flutter_secure_storage` — JWT токены;
- `connectivity_plus` — статус сети.

### React Admin (Web, опционально в MVP)

Для администраторов и аналитиков. Предпочтителен для сложных dashboard и таблиц.

**Функции:**
- управление Organization / Mine / BlastSite;
- управление пользователями и ролями;
- просмотр и сравнение отчётов;
- аналитика между BlastEvent;
- экспорт данных.

---

## 4. Go Backend API

**Отвечает за:**
- аутентификацию и авторизацию (JWT, RBAC);
- CRUD: Organization, Mine, BlastSite, User, Role;
- CRUD: BlastEvent, BlastPassport (метаданные);
- metadata MediaAsset (не сами файлы);
- pre-signed upload / download URL для MinIO;
- создание ProcessingJob и отправку в очередь;
- статусы ProcessingJob;
- ссылки на Report;
- audit log;
- edge/cloud sync endpoint.

**Go API не запускает ML и не держит модель в памяти.**

**Стек:**
- Go (net/http или chi/fiber);
- REST API + OpenAPI contract;
- `sqlc` для PostgreSQL;
- `pgx` для низкоуровневых запросов;
- JWT (RS256) — аутентификация для MVP;
- Keycloak (OIDC/SAML) — для enterprise SSO (Active Directory), после MVP;
- structured JSON logging (zerolog / slog);
- database migrations (goose / migrate).

**Pre-signed URL политика:**
- Upload URL: TTL 15 минут, одноразовый.
- Download URL (Report): TTL 1 час, генерируется по запросу (не хранится в БД).
- ML Inference Service работает с внутренними MinIO URI через internal network — без pre-signed.

---

## 5. Python Processing Workers

Workers выполняют тяжёлую асинхронную обработку.

**Задачи:**
1. OCR / LLM-экстракция полей из BlastPassport PDF.
2. Вызов ML Inference Service.
3. Обработка SegmentationResult: masks → polygon geometry.
4. Конвертация пикселей в мм через CalibrationProfile (stereo disparity).
5. Расчёт FragmentMetrics: P20 / P50 / P80, Rosin-Rammler distribution.
6. Генерация overlay-изображения.
7. Генерация PDF / XLSX / CSV Report.
8. Сохранение артефактов в MinIO.
9. Запись FragmentMetrics в PostgreSQL.
10. Обновление статуса ProcessingJob.

**Идемпотентность:**
- Каждый шаг проверяет `job_id` в БД перед записью.
- Повторный запуск не создаёт дубли Report и FragmentMetrics.

**Retry-стратегия:**
- 3 попытки с exponential backoff (10s → 30s → 90s).
- После 3 ошибок: задача → Dead Letter Queue (DLQ), статус job = `FAILED`.
- ML Inference Service недоступен: задача откладывается с `retry_after`, не теряется.
- Admin получает уведомление о FAILED jobs.

**LLM для OCR BlastPassport:**
- **По умолчанию (edge / on-premise):** локальный LLM (Ollama + Mistral 7B / LLaMA 3 8B). Данные не покидают периметр.
- **Cloud-only (если данные не под NDA):** GPT-4o Vision или Claude API.
- OCR confidence score хранится вместе с извлечёнными полями.
- Низкий confidence → статус `NEEDS_REVIEW`, запрос на ручную верификацию взрывнику.

---

## 6. ML Inference Service

Отдельный сервис. Единственная ответственность — inference.

**Принимает:** image URI (MinIO internal) или бинарные данные.
**Возвращает:** polygon masks, bbox, confidence score, model_version, runtime metadata.

**Не управляет:** пользователями, ролями, отчётами, карьерами, статусами.

**Причины изоляции:**
- GPU-нагрузка масштабируется независимо от бизнес-API.
- OOM в ML не валит Go API.
- Модель обновляется без redeploy backend.
- Разные runtime: CPU / GPU / Jetson / cloud.

**Стек:**
- Python + FastAPI;
- YOLOv8-seg (Ultralytics);
- ONNX Runtime или TensorRT для inference;
- Triton Inference Server (опционально, для production GPU-кластера).

**Model Registry (ModelVersion):**
- Каждая модель хранится в MinIO (artifact_path).
- В PostgreSQL: version, deploy_date, mAP, dataset_description, artifact_path.
- `SegmentationResult` и `FragmentMetrics` хранят `model_version`.
- При сравнении P80 между двумя BlastEvent — предупреждение если model_version различается.

---

## 7. Data Layer

### PostgreSQL + PostGIS

Основное хранилище:

| Сущность | Описание |
|----------|----------|
| `organizations` | Organization |
| `mines` | Mine (карьер), с координатами (PostGIS) |
| `blast_sites` | BlastSite (участок), с координатами (PostGIS) |
| `users` | User |
| `roles` / `permissions` | RBAC |
| `blast_events` | BlastEvent |
| `blast_passports` | BlastPassport metadata + extracted fields + confidence |
| `media_assets` | MediaAsset metadata (путь в MinIO, тип, размер) |
| `calibration_profiles` | CalibrationProfile (stereo parameters per BlastSite) |
| `processing_jobs` | ProcessingJob (status, retry_count, error_log) |
| `segmentation_results` | SegmentationResult (masks path, model_version) |
| `fragment_metrics` | FragmentMetrics (P20/P50/P80, calibration_method, uncertainty_percent, model_version) |
| `reports` | Report metadata (path в MinIO, format, generated_at) |
| `model_versions` | ModelVersion registry |
| `audit_logs` | Audit log (append-only) |

PostGIS: координаты Mine, BlastSite, точки съёмки, пространственные запросы.

### MinIO / S3

Бинарные данные:

| Бакет | Содержимое |
|-------|-----------|
| `blast-passports/` | PDF паспортов БВР |
| `media-assets/` | Фото развала |
| `segmentation-artifacts/` | JSON масок, overlay-изображения |
| `reports/` | PDF / XLSX / CSV отчёты |
| `ml-models/` | Артефакты моделей (ONNX, TensorRT) |

PostgreSQL хранит metadata и пути. Бинарные файлы только в MinIO.

### Task Queue

**MVP:** Redis + Celery.
- Наименьший overhead.
- Встроенный retry, result backend, DLQ через Celery.
- Простой деплой (один Redis контейнер).

**Production / Edge с sync:** NATS JetStream.
- Persistence + at-least-once delivery.
- Pub/sub для edge → cloud sync.
- Replay событий.

Kafka и RabbitMQ — рассматривать только при масштабе > 1000 BlastEvent/день.

---

## 8. Основной Pipeline

```
1.  User авторизуется (JWT).
2.  Admin создаёт Mine / BlastSite, назначает CalibrationProfile.
3.  Взрывник создаёт BlastEvent, загружает BlastPassport (PDF → MinIO).
4.  Go API создаёт ProcessingJob (шаг OCR), отправляет в очередь.
5.  Worker извлекает поля из BlastPassport (OCR/LLM), сохраняет с confidence score.
6.  Маркшейдер снимает развал стереокамерой, загружает MediaAsset (→ MinIO).
7.  Go API создаёт ProcessingJob (шаг SEGMENTATION).
8.  Worker вызывает ML Inference Service с image URI.
9.  ML Service возвращает SegmentationResult (masks, bbox, confidence, model_version).
10. Worker загружает CalibrationProfile (stereo baseline + focal length).
11. Worker конвертирует пиксели → мм через stereo disparity map.
12. Worker рассчитывает FragmentMetrics (P20/P50/P80, Rosin-Rammler, occluded_fraction).
13. Worker сравнивает фактический P80 с целевым из BlastPassport, генерирует рекомендации.
14. Worker генерирует Report (PDF/XLSX/CSV) → MinIO.
15. Worker записывает FragmentMetrics и Report metadata в PostgreSQL.
16. ProcessingJob → COMPLETED.
17. Go API отдаёт пользователю статус и download URL для Report.
```

**Обработка сбоев:** retry × 3 → DLQ → статус FAILED → уведомление Admin.

---

## 9. Роли и права (RBAC)

### Роли

| Роль | Описание |
|------|----------|
| `admin` | Системный администратор |
| `blasting_engineer` | Взрывник |
| `mine_surveyor` | Маркшейдер |

### Матрица прав

| Permission | admin | blasting_engineer | mine_surveyor |
|------------|:-----:|:-----------------:|:-------------:|
| `users.create` | ✓ | — | — |
| `users.update` | ✓ | — | — |
| `users.delete` | ✓ | — | — |
| `roles.assign` | ✓ | — | — |
| `mines.create` | ✓ | — | — |
| `blast_sites.create` | ✓ | — | — |
| `blast_sites.members.add` | ✓ | — | — |
| `blast_passports.create` | ✓ | ✓ | — |
| `blast_passports.update` | ✓ | ✓ | — |
| `media_assets.upload` | ✓ | — | ✓ |
| `reports.view` | ✓ | ✓ | ✓ |
| `reports.export` | ✓ | ✓ | ✓ |
| `reports.update` | ✓ | — | — |
| `recommendations.view` | ✓ | ✓ | — |

Реализация: RBAC через permissions, не хардкоженные проверки ролей.

---

## 10. Калибровка — ключевой технический риск

Перевод пикселей в миллиметры — основной источник погрешности системы.
**Используется стереокамера, подключаемая к телефону/планшету.**

### Методы калибровки (по приоритету)

1. **Stereo disparity map (основной метод).**
   Стереопара изображений → depth map через SGM/BM алгоритм → реальные XYZ-координаты каждого пикселя.
   Требует: `stereo_baseline_mm` (расстояние между объективами) и `focal_length_px` — хранятся в `CalibrationProfile`.
   Точность: ±2–5 мм на дистанции съёмки 1–5 м.

2. **Физический scale bar в кадре.**
   Объект известного размера — резервный и валидационный метод.

3. **Эмпирический коэффициент участка.**
   Только fallback / legacy. Обязательно хранить `uncertainty_percent`. Результаты с этим методом нельзя сравнивать с методом 1 без поправки.

### CalibrationProfile

Каждый BlastSite имеет `CalibrationProfile`:

```
stereo_baseline_mm   — расстояние между объективами камеры
focal_length_px      — фокусное расстояние в пикселях (из калибровки камеры)
distortion_coeffs    — коэффициенты дисторсии линз
calibration_date     — дата калибровки
calibration_method   — "stereo_disparity" | "scale_bar" | "empirical"
uncertainty_percent  — оценка погрешности (%)
```

### FragmentMetrics хранят

```
calibration_method
calibration_profile_id
uncertainty_percent
model_version
occluded_fraction    — доля поверхности кучи, перекрытой верхними фрагментами
```

**Правило:** сравнение P80 между BlastEvent с разными `calibration_method` выдаёт явное предупреждение пользователю.

---

## 11. Offline и Edge

### Offline на устройстве (Flutter)

Flutter App хранит локально (`drift`):
- черновики BlastPassport;
- MediaAsset до загрузки;
- очередь действий (sync queue);
- статусы синхронизации;
- последние Report metadata.

При появлении связи: sync queue → Go API (идемпотентные запросы с `client_id + sequence_number`).

### Edge Node

Для автономной работы на объекте — весь backend локально:
- Go API;
- Python Workers;
- ML Inference Service;
- PostgreSQL + PostGIS;
- MinIO;
- Redis + Celery;
- Flutter App endpoint.

**Устройство:** industrial PC или NVIDIA Jetson AGX Orin.

### Edge → Cloud Sync: разрешение конфликтов

| Тип данных | Стратегия |
|------------|-----------|
| BlastPassport (черновик) | Last-Write-Wins по `updated_at` + `device_id` |
| MediaAsset | Immutable after upload (конфликтов нет) |
| ProcessingJob (COMPLETED) | Immutable (финальные метрики не изменяются) |
| FragmentMetrics | Immutable after job COMPLETED |
| Report | Immutable after generation |
| Audit log | Append-only, merge по timestamp + device_id |

Если `updated_at` совпадает на edge и cloud — оба варианта сохраняются как конфликтующие версии, Admin получает уведомление.

---

## 12. Мониторинг и Observability

Все сервисы экспортируют:
- `/health` — liveness + readiness.
- `/metrics` — Prometheus endpoint.

**Метрики (Prometheus + Grafana):**
- `job_duration_seconds` — histogram по шагам pipeline.
- `job_queue_depth` — глубина очереди.
- `ml_inference_latency_seconds`.
- `job_failure_rate` — процент FAILED jobs.
- `api_request_latency_seconds` — p50, p95, p99.

**Трассировка:** OpenTelemetry → Jaeger.
Trace пробрасывается через: Go API → Celery task → Python Worker → ML Service.

**Логи:** structured JSON (zerolog / structlog) → Loki или ELK.

**Алерты:**
- ProcessingJob stuck > 15 минут.
- ML Inference Service недоступен.
- Queue depth > 50 задач.
- job_failure_rate > 10% за 5 минут.

---

## 13. SLA и Performance Targets

| Метрика | Целевое значение |
|---------|-----------------|
| API response latency (p95) | < 500 мс |
| Upload MediaAsset | < 30 с (при наличии сети) |
| ProcessingJob (1 фото) | < 5 минут |
| ProcessingJob (пакет > 10 фото) | < 15 минут |
| Report generation | < 60 с после завершения расчётов |
| System availability | 99% (edge), 99.9% (cloud) |

SLA определяют: размер worker pool, таймаут ML Service, необходимость GPU на edge.

---

## 14. MVP

### Состав

| Компонент | Статус |
|-----------|--------|
| Flutter Tablet App | Обязателен |
| Go Backend API | Обязателен |
| PostgreSQL + PostGIS | Обязателен |
| MinIO | Обязателен |
| Redis + Celery | Обязателен |
| Python Processing Worker | Обязателен |
| ML Inference Service (YOLOv8-seg ONNX) | Обязателен |
| React Admin (Web) | Опционально |
| Keycloak SSO | После MVP |
| NATS JetStream | После MVP (если нужен edge sync) |
| Triton Inference Server | После MVP |

### Функции MVP

- Авторизация (JWT, login/password).
- Роли: admin, blasting_engineer, mine_surveyor.
- Создание Organization / Mine / BlastSite / CalibrationProfile.
- Управление пользователями (Admin).
- Загрузка и ручной ввод BlastPassport (Взрывник).
- Загрузка MediaAsset со стереокамеры (Маркшейдер).
- Создание ProcessingJob → ML segmentation → FragmentMetrics → Report.
- Расчёт P80 через stereo disparity.
- Генерация PDF / CSV Report.
- Просмотр и выгрузка Report.
- Базовый offline upload queue (Flutter).
- Prometheus metrics + /health endpoints.

---

## Glossary

| Код / API | Русский термин | Описание |
|-----------|---------------|----------|
| `Organization` | Организация | Горнодобывающее предприятие |
| `Mine` | Карьер / Рудник | Объект добычи внутри Organization |
| `BlastSite` | Участок БВР | Конкретный участок внутри Mine |
| `BlastPassport` | Паспорт БВР | Технический документ параметров взрыва |
| `BlastEvent` | Событие взрыва | Факт проведения взрыва |
| `MediaAsset` | Медиа-актив | Фото/видео развала |
| `ProcessingJob` | Задача обработки | Задача в очереди; статусы: PENDING → RUNNING → COMPLETED / FAILED |
| `SegmentationResult` | Результат сегментации | Polygon masks + bbox + confidence от ML |
| `CalibrationProfile` | Профиль калибровки | Параметры стереокамеры для BlastSite |
| `FragmentMetrics` | Метрики фрагментации | P20/P50/P80, Rosin-Rammler, calibration_method |
| `Report` | Отчёт | PDF/XLSX/CSV артефакт по BlastEvent |
| `ModelVersion` | Версия модели | Запись в реестре ML-моделей (version, mAP, artifact_path) |
