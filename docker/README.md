# 🐘 PostgreSQL com pgvector para RAG

Este setup Docker provisiona PostgreSQL com a extensão pgvector, ideal para aplicações de RAG (Retrieval Augmented Generation).

## 🚀 Início Rápido

```bash
# Subir os serviços
docker-compose up -d

# Ver logs
docker-compose logs -f

# Parar os serviços
docker-compose down
```

## 📋 Serviços Incluídos

### PostgreSQL com pgvector
- **Porta**: 5432
- **Banco**: rag_database
- **Usuário**: rag_user
- **Senha**: rag_password_123

### PgAdmin (Interface Web)
- **URL**: http://localhost:8080
- **Email**: admin@rag.local
- **Senha**: admin123

## 🗄️ Estrutura do Banco

### Schema: `rag`

#### Tabela `documents`
- Armazena documentos completos com embeddings
- Suporte a vetores de 384 dimensões (all-MiniLM-L6-v2)
- Metadados em formato JSON

#### Tabela `chunks`
- Armazena pedaços de documentos para RAG eficiente
- Referência ao documento original
- Embeddings por chunk

### Funções Disponíveis

#### `rag.similarity_search()`
Busca documentos por similaridade vetorial:
```sql
SELECT * FROM rag.similarity_search(
    '[0.1, 0.2, ...]'::vector,  -- embedding da query
    0.7,                        -- threshold de similaridade
    10                          -- número máximo de resultados
);
```

#### `rag.chunk_similarity_search()`
Busca chunks por similaridade:
```sql
SELECT * FROM rag.chunk_similarity_search(
    '[0.1, 0.2, ...]'::vector,
    0.7,
    10
);
```

## 🔧 Configuração

### Variáveis de Ambiente
Edite `config.env` para personalizar:
- Credenciais do banco
- Portas dos serviços
- Configurações do PgAdmin

### Conexão Python
```python
import psycopg2
from pgvector.psycopg2 import register_vector

# Conectar ao banco
conn = psycopg2.connect(
    host="localhost",
    port=5432,
    database="rag_database",
    user="rag_user",
    password="rag_password_123"
)

# Registrar tipo vector
register_vector(conn)
```

## 📊 Dados de Exemplo

O banco é inicializado com documentos de exemplo sobre:
- Introdução ao Machine Learning
- RAG (Retrieval Augmented Generation)

## 🛠️ Comandos Úteis

```bash
# Conectar ao PostgreSQL via CLI
docker exec -it rag_postgres psql -U rag_user -d rag_database

# Backup do banco
docker exec rag_postgres pg_dump -U rag_user rag_database > backup.sql

# Restaurar backup
docker exec -i rag_postgres psql -U rag_user -d rag_database < backup.sql

# Ver espaço usado pelos índices
docker exec rag_postgres psql -U rag_user -d rag_database -c "
SELECT schemaname, tablename, indexname, pg_size_pretty(pg_relation_size(indexrelid))
FROM pg_stat_user_indexes 
WHERE schemaname = 'rag';"
```

## 🔍 Monitoramento

### Verificar Performance dos Índices
```sql
SELECT 
    schemaname,
    tablename,
    indexname,
    idx_scan,
    idx_tup_read,
    idx_tup_fetch
FROM pg_stat_user_indexes 
WHERE schemaname = 'rag';
```

### Estatísticas de Uso
```sql
SELECT 
    schemaname,
    tablename,
    n_tup_ins,
    n_tup_upd,
    n_tup_del,
    n_live_tup
FROM pg_stat_user_tables 
WHERE schemaname = 'rag';
```

