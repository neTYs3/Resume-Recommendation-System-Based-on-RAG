# Resume Recommendation System Based on RAG

一个面向人力资源场景的 RAG 简历推荐系统，支持：

- 简历上传与解析
- 多格式简历入库（`pdf`、`docx`、`md`、`txt`、`jpg`、`png`）
- 基于 Milvus + Elasticsearch + MongoDB 的混合检索
- Streamlit 可视化交互页面
- 基于大模型的招聘需求理解、候选人推荐和追问

## 项目结构

```text
.
├─ app.py                   # Streamlit 入口
├─ config.py                # 配置
├─ system_data_init.py      # 本地简历初始化入库脚本
├─ rag/
│  ├─ chain.py              # RAG chain
│  └─ rag_pipeline.py       # Agent 与意图识别流程
├─ src/
│  ├─ document_processor.py # 简历解析与切块
│  └─ vector_store.py       # 向量库/ES/Mongo 读写
└─ scripts/
   ├─ start_local_services.ps1
   └─ stop_local_services.ps1
```

## 环境要求

- Python 3.11 或 3.12
- Conda（推荐）
- Docker Desktop
- DashScope API Key

## 依赖服务

本项目依赖以下本地服务：

- MongoDB
- Milvus
- Elasticsearch

开发时推荐直接使用 Docker 启动这些服务。

## 配置

复制 `.env.example`，按需设置环境变量：

```powershell
copy .env.example .env
```

关键配置项：

```env
MONGO_HOST=localhost
MONGO_PORT=27017
MONGO_DB=resume_db
MONGO_USER=root
MONGO_PASSWORD=123456

MILVUS_HOST=localhost
MILVUS_PORT=19530
MILVUS_COLLECTION_NAME=resume_embeddings

ES_HOST=http://localhost:9200
ES_INDEX_NAME=resume_chunks

DASHSCOPE_API_KEY=your_api_key_here
```

说明：

- 仓库中不包含真实 API Key。
- `config.py` 默认不会内置真实密钥，运行前请自行配置 `DASHSCOPE_API_KEY`。
- 示例密码仅用于本地开发，生产环境请自行修改。

## 安装依赖

建议先创建并激活 Conda 环境：

```powershell
conda create -n SmartRecruitMilvus26 python=3.11 -y
conda activate SmartRecruitMilvus26
pip install -r requirements.txt
```

## 启动本地服务

如果你使用本项目自带脚本：

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\start_local_services.ps1
```

如果你已经自己启动好了 Docker 服务，只要确保下面端口可用即可：

- MongoDB: `27017`
- Milvus: `19530`
- Elasticsearch: `9200`

## 初始化简历数据

把本地简历文件放到 `data/resume/` 目录后执行：

```powershell
python .\system_data_init.py
```

## 启动项目

在项目根目录运行：

```powershell
python -m streamlit run app.py --server.port 8502
```

浏览器打开：

[http://localhost:8502](http://localhost:8502)

## 常见问题

### 1. `name 'c' is not defined`

这是 `rag/chain.py` 中残留调试字符导致的问题，当前版本已修复。

### 2. Elasticsearch 连接失败

先确认本地 ES 是否存活：

```powershell
docker start smartrecruit-elasticsearch
```

### 3. `No module named 'markdown'`

补装依赖：

```powershell
pip install markdown
```

## 安全说明

上传仓库时已排除以下内容：

- 本地简历数据 `data/`
- 日志目录 `logs/`
- 临时目录 `temp/`
- IDE 配置和缓存文件

如果你要继续公开分享这个项目，建议再检查：

- 是否在其他文件中写入了新的 API Key
- 是否误提交了个人简历样本
- 是否误提交了本地运行日志

## License

仅供学习与研究使用。
