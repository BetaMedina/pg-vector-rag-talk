# 🐍 Preset de Ambiente Virtual Python

Configuração rápida e padronizada para ambientes virtuais Python usando **Makefile**.

## 🚀 Início Rápido

```bash
# Ver todos os comandos disponíveis
make help

# Configurar ambiente virtual
make setup

# Ver status do ambiente
make status
```

## 📋 Pré-requisitos

- Python 3.8+
- Make (Windows: `choco install make` ou use WSL)

## 🛠️ Comandos Principais

| Comando | Descrição |
|---------|-----------|
| `make setup` | Cria e configura o ambiente virtual |
| `make install` | Instala/atualiza dependências |
| `make clean` | Remove o ambiente virtual |
| `make status` | Mostra status do ambiente |
| `make test` | Executa testes |
| `make format` | Formata código com black |
| `make lint` | Executa linting |
| `make jupyter` | Inicia Jupyter Notebook |
| `make freeze` | Atualiza requirements.txt |
| `make all` | Recria completamente o ambiente |

## 📦 Dependências Incluídas

- **Análise**: numpy, pandas, matplotlib, seaborn
- **Web**: flask, requests
- **Dev**: pytest, black, flake8
- **Jupyter**: jupyter, ipykernel
- **Utils**: python-dotenv, tqdm

## 🔧 Personalização

Edite `requirements.txt` e execute `make install` para atualizar dependências.

---

**Simples, rápido e profissional** ⚡
