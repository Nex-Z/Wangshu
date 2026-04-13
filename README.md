# 望舒 Wangshu

望舒是一款 RSS 阅读工具，帮助用户从算法社媒中抽身，主动经营自己的信息世界。这个初始化版本聚焦订阅首页与订阅管理：跨来源时间线、订阅源增删改查、拉取 RSS/Atom、入库与阅读详情。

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

RSS 拉取默认超时为 45 秒，可通过 `.env` 中的 `RSS_FETCH_TIMEOUT_SECONDS` 调整。`rsshub.app` 官方公共实例可能会限制部分 Feed Reader 或慢源，长期使用建议替换为自建 RSSHub 地址。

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

- `POST /api/feeds`：添加订阅源，JSON body：`{"title":"少数派","url":"https://example.com/feed.xml"}`
- `GET /api/feeds`：获取订阅源列表
- `PUT /api/feeds/:id`：更新订阅源标题和 URL
- `PUT /api/feeds/order`：更新订阅源管理排序，JSON body：`{"feed_ids":[1,2,3]}`
- `DELETE /api/feeds/:id`：删除订阅源
- `GET /api/articles`：获取跨来源时间线（按发布时间倒序，包含来源标记）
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
