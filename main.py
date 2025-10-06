import psycopg2
import json
from sentence_transformers import SentenceTransformer
from pgvector.psycopg2 import register_vector
import numpy as np
import wikipedia

DB_CONFIG = {
    'host': 'localhost',
    'port': 5432,
    'database': 'rag_database',
    'user': 'user',
    'password': 'pass'
}

def connect_db():
    try:
        conn = psycopg2.connect(**DB_CONFIG)
        register_vector(conn)
        return conn
    except Exception as e:
        print(f"Erro ao conectar: {e}")
        return None

def save_embeddings_to_db(conn, title, content, embedding, metadata=None):
    """Salva um único embedding no banco de dados"""
    try:
        with conn.cursor() as cur:
            if hasattr(embedding, 'tolist'):
                embedding_list = embedding.tolist()
            else:
                embedding_list = list(embedding)
            
            cur.execute("""
                INSERT INTO rag.documents (title, content, embedding, metadata)
                VALUES (%s, %s, %s, %s)
                RETURNING id
            """, (
                title,
                content,
                embedding_list,  
                json.dumps(metadata or {})
            ))
            
            doc_id = cur.fetchone()[0]
            print(f"{title} salvo com ID: {doc_id}")
            conn.commit()
            return doc_id
            
    except Exception as e:
        print(f"Erro ao salvar no banco: {e}")
        conn.rollback()
        return None

def search_similar(conn, query, model, limit=5):
    try:
        query_embedding = model.encode(query)
        
        with conn.cursor() as cur:
            cur.execute("""
                SELECT 
                    id,
                    title,
                    content,
                    1 - (embedding <=> %s::vector) as similarity,
                    metadata
                FROM rag.documents
                WHERE 1 - (embedding <=> %s::vector) > %s
                ORDER BY embedding <=> %s::vector
                LIMIT %s
            """, (query_embedding.tolist(), query_embedding.tolist(), 0.5, query_embedding.tolist(), limit))
            results = cur.fetchall()
            print(f"\nBuscando por: '{query}'")
            print("-" * 60)
            
            if results:
                for result in results:
                    id, title, content, similarity, metadata = result
                    print(f"📄 {title} (Similaridade: {similarity:.3f})")
                    print(f"   {content}")
                    print()
            else:
                print("Nenhum resultado encontrado")
    except Exception as e:
        print(f"Erro na busca: {e}")

def chunk_by_words(text, chunk_size=500):
    words = text.split()
    for i in range(0, len(words), chunk_size):
        yield " ".join(words[i:i + chunk_size])


def main():
    print("Salvando embeddings no pgvector")
    print("=" * 50)
    conn = connect_db()
    if not conn:
        return
    
    try:
        model = SentenceTransformer("all-MiniLM-L6-v2")
        
        wikipedia.set_lang("pt")
        titulos = wikipedia.random(pages=50)
        artigos = []
        for titulo in titulos:
            try:
                page = wikipedia.page(titulo)
                artigos.append((titulo, page.content))
            except Exception as e:
                print(f"Erro ao buscar '{titulo}': {e}")
        
        for i, (titulo, artigo) in enumerate(artigos):
            print(f"Processando artigo {i+1}: {titulo}")
            embeddings = []
            
            chunks = list(chunk_by_words(artigo, 500))
            
            if len(chunks) == 1:
                article_embedding = model.encode(artigo)
            else:
                for chunk in chunks:
                    embedding = model.encode(chunk)
                    embeddings.append(embedding)
                article_embedding = np.mean(embeddings, axis=0)
            
            save_embeddings_to_db(
                conn, 
                titulo,       
                artigo, 
                article_embedding,
                {'source': 'wikipedia', 'chunks_count': len(chunks), 'index': i}
            )

        queries = [
            "Quais os efeitos negativos de fumar tabaco ? ",
            "Qual animação americana foi criada por Matt Groening?"
        ]
        
        for query in queries:
            search_similar(conn, query, model)
        
    finally:
        conn.close()
        print("Conexão fechada!")

if __name__ == "__main__":
    main()