# 望舒 Wangshu

望舒是一款 RSS 阅读工具，帮助用户从算法社媒中抽身，主动经营自己的信息世界。这个初始化版本聚焦浏览页：添加订阅源、拉取 RSS/Atom、入库、查看文章列表、进入阅读页和手动刷新。

## 技术栈

- App：Flutter、go_router、Riverpod、dio
- Server：Go、Gin、GORM、gofeed
- Database：PostgreSQL
- DevOps：Docker、docker-compose

## 目录

```text
wangshu/
├── app/              # Flutter iOS/Android 客户端
├── server/           # Go + Gin 后端
├── docker-compose.yml
└── README.md
```

## 本地运行

启动 PostgreSQL 和后端：

```bash
docker compose up --build
```

服务端配置可以从环境变量或 `.env` 读取。复制示例文件后按需修改：

```bash
cd server
cp .env.example .env
go run .
```

服务端启动时会依次尝试读取当前工作目录的 `.env`、`config/.env`，以及构建后可执行文件同层级目录的 `.env`、`config/.env`。系统环境变量优先级更高，不会被 `.env` 覆盖。

健康检查：

```bash
curl http://localhost:8080/healthz
```

启动 Flutter：

```bash
cd app
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080/api
```

Android 模拟器访问宿主机服务使用 `10.0.2.2`。iOS 模拟器可改成：

```bash
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8080/api
```

## 后端接口

- `POST /api/feeds`：添加订阅源，JSON body：`{"url":"https://example.com/feed.xml"}`
- `GET /api/feeds`：获取订阅源列表
- `GET /api/feeds/:id/articles`：获取某个源的文章列表
- `POST /api/feeds/:id/refresh`：手动刷新某个源
- `GET /api/explore`：探索占位数据
- `GET /api/profile`：我的占位数据

## 数据库

服务启动时会通过 GORM AutoMigrate 初始化：

- `feeds`
- `articles`
- `tags`
- `user_preferences`

`server/migrations` 下保留了 golang-migrate 风格的初始化 SQL，方便后续从自动迁移切到显式迁移。
