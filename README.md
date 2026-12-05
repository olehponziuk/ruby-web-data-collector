# Web Data Collector

Ruby-застосунок збирає каталог відеочіпів із сайту, фільтрує, зберігає в SQLite та експортує в JSON. Процес можна описати власною DSL.

## Вимоги

Docker Desktop. Залежності з `Gemfile` встановлюються автоматично.

## Запуск

```bash
docker compose up -d --build
```

Swagger: http://localhost:5003

| Дія | Команда |
|---|---|
| Частина I | `docker compose run --rm app ruby main.rb` |
| Записи з бази | `docker compose run --rm app ruby main.rb show` |
| Частина II, DSL | `docker compose run --rm app ruby main.rb dsl/products_pipeline.rb` |
| Тести | `docker compose run --rm app rake test` |

Сайт: http://localhost:8088

## Конфігурація

`config/settings.yml`: назва і рівень журналу, адреса й таймаут, селектори полів, мінімальна ціна, база SQLite, вихідний файл.

## Поля

| Поле | Селектор |
|---|---|
| name | `.product-title` |
| price | `.product-price` |
| category | `.product-category` |
| url | `.product-title`, атрибут `href` |

`name` і `url` обов'язкові. `url` унікальний.

## DSL

Файл `dsl/products_pipeline.rb`: `pipeline`, `source`, `extract`, `field`, `filter`, `save_to`, `export`.
Фільтри виконуються по черзі, далі проходять записи, для яких блок повернув `true`. Опис перевіряється до запуску.

## Приклад результату

```
web_data_collector
Received: 7
After filter: 6
New in database: 6, total: 6
File: output/items.json
```
