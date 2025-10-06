# Makefile para gerenciamento de ambiente virtual Python
# Uso: make <comando>

# Variáveis
PYTHON := python
VENV := venv
PIP := $(VENV)/bin/pip
PYTHON_VENV := $(VENV)/bin/python

# Detecta o sistema operacional
ifeq ($(OS),Windows_NT)
	PYTHON := python
	PIP := $(VENV)/Scripts/pip
	PYTHON_VENV := $(VENV)/Scripts/python
	ACTIVATE := $(VENV)/Scripts/activate
else
	ACTIVATE := $(VENV)/bin/activate
endif

# Cores para output
GREEN := \033[0;32m
YELLOW := \033[1;33m
RED := \033[0;31m
NC := \033[0m # No Color

.PHONY: help setup install clean test format lint jupyter run dev status update freeze

# Comando padrão
help: ## Mostra esta mensagem de ajuda
	@echo "$(GREEN)Comandos disponíveis:$(NC)"
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "  $(YELLOW)%-15s$(NC) %s\n", $$1, $$2}'

setup: ## Cria e configura o ambiente virtual
	@echo "$(GREEN)Criando ambiente virtual...$(NC)"
	@if [ -d "$(VENV)" ]; then \
		echo "$(YELLOW)Removendo ambiente virtual existente...$(NC)"; \
		rm -rf $(VENV); \
	fi
	$(PYTHON) -m venv $(VENV)
	@echo "$(GREEN)Atualizando pip...$(NC)"
	$(PIP) install --upgrade pip
	@echo "$(GREEN)Instalando dependências...$(NC)"
	$(PIP) install -r requirements.txt
	@echo "$(GREEN)✓ Ambiente virtual configurado com sucesso!$(NC)"
	@echo "$(YELLOW)Para ativar manualmente: source $(ACTIVATE)$(NC)"

install: $(VENV) ## Instala/atualiza dependências
	@echo "$(GREEN)Instalando dependências...$(NC)"
	$(PIP) install -r requirements.txt
	@echo "$(GREEN)✓ Dependências instaladas!$(NC)"

$(VENV):
	@echo "$(RED)Ambiente virtual não encontrado!$(NC)"
	@echo "$(YELLOW)Execute 'make setup' primeiro$(NC)"
	@exit 1

clean: ## Remove o ambiente virtual
	@echo "$(YELLOW)Removendo ambiente virtual...$(NC)"
	@if [ -d "$(VENV)" ]; then \
		rm -rf $(VENV); \
		echo "$(GREEN)✓ Ambiente virtual removido!$(NC)"; \
	else \
		echo "$(YELLOW)Nenhum ambiente virtual encontrado$(NC)"; \
	fi

test: $(VENV) ## Executa testes com pytest
	@echo "$(GREEN)Executando testes...$(NC)"
	$(PYTHON_VENV) -m pytest -v

format: $(VENV) ## Formata código com black
	@echo "$(GREEN)Formatando código...$(NC)"
	$(PYTHON_VENV) -m black .
	@echo "$(GREEN)✓ Código formatado!$(NC)"

lint: $(VENV) ## Executa linting com flake8
	@echo "$(GREEN)Executando linting...$(NC)"
	$(PYTHON_VENV) -m flake8 .

jupyter: $(VENV) ## Inicia Jupyter Notebook
	@echo "$(GREEN)Iniciando Jupyter Notebook...$(NC)"
	$(PYTHON_VENV) -m jupyter notebook

run: $(VENV) ## Executa o script principal (main.py)
	@if [ -f "main.py" ]; then \
		echo "$(GREEN)Executando main.py...$(NC)"; \
		$(PYTHON_VENV) main.py; \
	else \
		echo "$(RED)Arquivo main.py não encontrado!$(NC)"; \
		echo "$(YELLOW)Crie um arquivo main.py ou especifique o arquivo: make run FILE=seu_arquivo.py$(NC)"; \
	fi

dev: $(VENV) ## Modo desenvolvimento (instala dependências de dev)
	@echo "$(GREEN)Instalando dependências de desenvolvimento...$(NC)"
	$(PIP) install -e .
	@echo "$(GREEN)✓ Modo desenvolvimento ativado!$(NC)"

status: ## Mostra status do ambiente virtual
	@echo "$(GREEN)Status do Ambiente Virtual:$(NC)"
	@if [ -d "$(VENV)" ]; then \
		echo "$(GREEN)✓ Ambiente virtual: CRIADO$(NC)"; \
		echo "$(YELLOW)Localização: $(VENV)$(NC)"; \
		echo "$(YELLOW)Python: $$($(PYTHON_VENV) --version)$(NC)"; \
		echo "$(YELLOW)Pip: $$($(PIP) --version)$(NC)"; \
		echo "$(GREEN)Pacotes instalados:$(NC)"; \
		$(PIP) list --format=columns; \
	else \
		echo "$(RED)✗ Ambiente virtual: NÃO CRIADO$(NC)"; \
		echo "$(YELLOW)Execute 'make setup' para criar$(NC)"; \
	fi

update: $(VENV) ## Atualiza todas as dependências
	@echo "$(GREEN)Atualizando dependências...$(NC)"
	$(PIP) install --upgrade pip
	$(PIP) install --upgrade -r requirements.txt
	@echo "$(GREEN)✓ Dependências atualizadas!$(NC)"

freeze: $(VENV) ## Gera requirements.txt com versões atuais
	@echo "$(GREEN)Gerando requirements.txt...$(NC)"
	$(PIP) freeze > requirements.txt
	@echo "$(GREEN)✓ requirements.txt atualizado!$(NC)"

# Comandos compostos
all: clean setup ## Recria completamente o ambiente
	@echo "$(GREEN)✓ Ambiente completamente reconfigurado!$(NC)"

check: lint test ## Executa linting e testes
	@echo "$(GREEN)✓ Verificações concluídas!$(NC)"

# Comandos Docker
docker-up: ## Inicia os serviços Docker (PostgreSQL + PgAdmin)
	@echo "$(GREEN)Iniciando serviços Docker...$(NC)"
	@cd docker && docker-compose up -d
	@echo "$(GREEN)✓ Serviços iniciados!$(NC)"
	@echo "$(YELLOW)PostgreSQL: localhost:5432$(NC)"
	@echo "$(YELLOW)User: user | Password: pass$(NC)"

docker-down: ## Para os serviços Docker
	@echo "$(YELLOW)Parando serviços Docker...$(NC)"
	@cd docker && docker-compose down
	@echo "$(GREEN)✓ Serviços parados!$(NC)"

docker-logs: ## Mostra logs dos serviços Docker
	@cd docker && docker-compose logs -f

docker-restart: docker-down docker-up ## Reinicia os serviços Docker

docker-clean: ## Remove volumes e dados do Docker
	@echo "$(RED)Removendo dados do Docker...$(NC)"
	@cd docker && docker-compose down -v
	@docker system prune -f
	@echo "$(GREEN)✓ Limpeza concluída!$(NC)"

db-connect: ## Conecta ao PostgreSQL via CLI
	@echo "$(GREEN)Conectando ao PostgreSQL...$(NC)"
	@docker exec -it rag_postgres psql -U user -d rag_database
