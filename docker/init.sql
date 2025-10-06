-- Script de inicialização do banco PostgreSQL com pgvector
-- Este script é executado automaticamente na primeira inicialização

-- Criar extensão pgvector
CREATE EXTENSION IF NOT EXISTS vector;

-- Criar schema para organizar as tabelas
CREATE SCHEMA IF NOT EXISTS rag;

-- Criar tabela para armazenar documentos e seus embeddings
CREATE TABLE IF NOT EXISTS rag.documents (
    id SERIAL PRIMARY KEY,
    title VARCHAR(255) NOT NULL,
    content TEXT NOT NULL,
    embedding vector(384), -- 384 dimensões para all-MiniLM-L6-v2
    metadata JSONB DEFAULT '{}',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Criar índice para busca por similaridade de vetores
CREATE INDEX IF NOT EXISTS documents_embedding_idx 
ON rag.documents USING ivfflat (embedding vector_cosine_ops) 
WITH (lists = 100);

-- Criar índice para busca textual
CREATE INDEX IF NOT EXISTS documents_content_idx 
ON rag.documents USING gin(to_tsvector('portuguese', content));

-- Criar tabela para chunks de documentos (para RAG mais eficiente)
CREATE TABLE IF NOT EXISTS rag.chunks (
    id SERIAL PRIMARY KEY,
    document_id INTEGER REFERENCES rag.documents(id) ON DELETE CASCADE,
    chunk_text TEXT NOT NULL,
    chunk_embedding vector(384),
    chunk_order INTEGER NOT NULL,
    metadata JSONB DEFAULT '{}',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT CURRENT_TIMESTAMP
);

-- Criar índice para chunks
CREATE INDEX IF NOT EXISTS chunks_embedding_idx 
ON rag.chunks USING ivfflat (chunk_embedding vector_cosine_ops) 
WITH (lists = 100);

CREATE INDEX IF NOT EXISTS chunks_document_id_idx 
ON rag.chunks(document_id);

-- Função para atualizar timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Trigger para atualizar updated_at automaticamente
CREATE TRIGGER update_documents_updated_at 
    BEFORE UPDATE ON rag.documents 
    FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Função para busca por similaridade
CREATE OR REPLACE FUNCTION rag.similarity_search(
    query_embedding vector(384),
    match_threshold float DEFAULT 0.7,
    match_count int DEFAULT 10
)
RETURNS TABLE (
    id int,
    title varchar,
    content text,
    similarity float,
    metadata jsonb
)
LANGUAGE sql STABLE
AS $$
    SELECT 
        d.id,
        d.title,
        d.content,
        1 - (d.embedding <=> query_embedding) as similarity,
        d.metadata
    FROM rag.documents d
    WHERE 1 - (d.embedding <=> query_embedding) > match_threshold
    ORDER BY d.embedding <=> query_embedding
    LIMIT match_count;
$$;

-- Função para busca por similaridade em chunks
CREATE OR REPLACE FUNCTION rag.chunk_similarity_search(
    query_embedding vector(384),
    match_threshold float DEFAULT 0.7,
    match_count int DEFAULT 10
)
RETURNS TABLE (
    chunk_id int,
    document_id int,
    document_title varchar,
    chunk_text text,
    similarity float,
    metadata jsonb
)
LANGUAGE sql STABLE
AS $$
    SELECT 
        c.id as chunk_id,
        c.document_id,
        d.title as document_title,
        c.chunk_text,
        1 - (c.chunk_embedding <=> query_embedding) as similarity,
        c.metadata
    FROM rag.chunks c
    JOIN rag.documents d ON c.document_id = d.id
    WHERE 1 - (c.chunk_embedding <=> query_embedding) > match_threshold
    ORDER BY c.chunk_embedding <=> query_embedding
    LIMIT match_count;
$$;

-- Inserir dados de exemplo
INSERT INTO rag.documents (title, content, metadata) VALUES 
(
    'Introdução ao Machine Learning',
    'Machine Learning é uma área da inteligência artificial focada no desenvolvimento de algoritmos que podem aprender e fazer previsões com base em dados. É amplamente utilizado em diversas aplicações como reconhecimento de imagens, processamento de linguagem natural e sistemas de recomendação.',
    '{"category": "AI", "difficulty": "beginner"}'
),
(
    'RAG - Retrieval Augmented Generation',
    'RAG (Retrieval Augmented Generation) é uma técnica que combina recuperação de informações com geração de texto. Permite que modelos de linguagem acessem conhecimento externo através de busca em bases de dados vetoriais, melhorando a precisão e relevância das respostas.',
    '{"category": "NLP", "difficulty": "intermediate"}'
);

-- Mensagem de sucesso
DO $$
BEGIN
    RAISE NOTICE 'Banco de dados inicializado com sucesso!';
    RAISE NOTICE 'Schema: rag';
    RAISE NOTICE 'Tabelas: documents, chunks';
    RAISE NOTICE 'Extensão pgvector habilitada';
END $$;
