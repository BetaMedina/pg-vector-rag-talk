"""
Exemplo de uso do PostgreSQL com pgvector para RAG
Execute: python database_example.py
"""

import os
import psycopg2
import numpy as np
from sentence_transformers import SentenceTransformer
from pgvector.psycopg2 import register_vector
from dotenv import load_dotenv

# Carregar variáveis de ambiente
load_dotenv('docker/config.env')

# Configurações do banco
DB_CONFIG = {
    'host': 'localhost',
    'port': 5432,
    'database': 'rag_database',
    'user': 'user',
    'password': 'pass'
}

def connect_db():
    """Conecta ao banco PostgreSQL"""
    try:
        conn = psycopg2.connect(**DB_CONFIG)
        register_vector(conn)
        print("✅ Conectado ao PostgreSQL com pgvector!")
        return conn
    except Exception as e:
        print(f"❌ Erro ao conectar: {e}")
        return None

def insert_document(conn, title, content, model):
    """Insere um documento com embedding no banco"""
    try:
        # Gerar embedding
        embedding = model.encode(content)
        
        with conn.cursor() as cur:
            cur.execute("""
                INSERT INTO rag.documents (title, content, embedding, metadata)
                VALUES (%s, %s, %s, %s)
                RETURNING id
            """, (title, content, embedding.tolist(), {'source': 'python_example'}))
            
            doc_id = cur.fetchone()[0]
            conn.commit()
            print(f"✅ Documento inserido com ID: {doc_id}")
            return doc_id
            
    except Exception as e:
        print(f"❌ Erro ao inserir documento: {e}")
        conn.rollback()
        return None

def search_similar_documents(conn, query, model, threshold=0.7, limit=5):
    """Busca documentos similares usando embedding"""
    try:
        # Gerar embedding da query
        query_embedding = model.encode(query)
        
        with conn.cursor() as cur:
            cur.execute("""
                SELECT * FROM rag.similarity_search(%s, %s, %s)
            """, (query_embedding.tolist(), threshold, limit))
            
            results = cur.fetchall()
            
            print(f"\n🔍 Resultados para: '{query}'")
            print("-" * 50)
            
            for result in results:
                id, title, content, similarity, metadata = result
                print(f"ID: {id}")
                print(f"Título: {title}")
                print(f"Similaridade: {similarity:.3f}")
                print(f"Conteúdo: {content[:100]}...")
                print(f"Metadata: {metadata}")
                print("-" * 50)
                
            return results
            
    except Exception as e:
        print(f"❌ Erro na busca: {e}")
        return []

def list_all_documents(conn):
    """Lista todos os documentos no banco"""
    try:
        with conn.cursor() as cur:
            cur.execute("""
                SELECT id, title, 
                       LEFT(content, 50) as content_preview,
                       created_at
                FROM rag.documents 
                ORDER BY created_at DESC
            """)
            
            results = cur.fetchall()
            
            print("\n📚 Documentos no banco:")
            print("-" * 60)
            
            for result in results:
                id, title, preview, created_at = result
                print(f"ID: {id} | {title}")
                print(f"Preview: {preview}...")
                print(f"Criado em: {created_at}")
                print("-" * 60)
                
            return results
            
    except Exception as e:
        print(f"❌ Erro ao listar documentos: {e}")
        return []

def main():
    """Função principal de exemplo"""
    print("🚀 Exemplo de RAG com PostgreSQL + pgvector")
    print("=" * 50)
    
    # Conectar ao banco
    conn = connect_db()
    if not conn:
        return
    
    # Carregar modelo de embeddings
    print("📥 Carregando modelo de embeddings...")
    model = SentenceTransformer("all-MiniLM-L6-v2")
    print("✅ Modelo carregado!")
    
    try:
        # Listar documentos existentes
        list_all_documents(conn)
        
        # Inserir novos documentos
        print("\n📝 Inserindo novos documentos...")
        
        documents = [
            {
                "title": "Python para Data Science",
                "content": "Python é uma linguagem de programação muito popular para ciência de dados. Oferece bibliotecas como pandas, numpy, scikit-learn e matplotlib que facilitam análise e visualização de dados."
            },
            {
                "title": "Redes Neurais Profundas",
                "content": "Deep Learning utiliza redes neurais com múltiplas camadas para resolver problemas complexos. É amplamente usado em visão computacional, processamento de linguagem natural e reconhecimento de padrões."
            }
        ]
        
        for doc in documents:
            insert_document(conn, doc["title"], doc["content"], model)
        
        # Fazer buscas por similaridade
        queries = [
            "análise de dados com Python",
            "inteligência artificial e aprendizado",
            "processamento de linguagem natural"
        ]
        
        for query in queries:
            search_similar_documents(conn, query, model)
        
        # Estatísticas do banco
        print("\n📊 Estatísticas do banco:")
        with conn.cursor() as cur:
            cur.execute("SELECT COUNT(*) FROM rag.documents")
            doc_count = cur.fetchone()[0]
            print(f"Total de documentos: {doc_count}")
            
            cur.execute("SELECT COUNT(*) FROM rag.chunks")
            chunk_count = cur.fetchone()[0]
            print(f"Total de chunks: {chunk_count}")
        
    finally:
        conn.close()
        print("\n✅ Conexão fechada!")

if __name__ == "__main__":
    main()
