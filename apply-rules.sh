#!/bin/bash

# 🌟 Скрипт для применения правил разработки
# Использование: ./apply-rules.sh <тип-проекта> <путь-к-проекту>

set -e

# Цвета для вывода
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Путь к директории пакета (важно для установки как зависимость)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RULES_ROOT="$SCRIPT_DIR"

# Функция для вывода сообщений
log() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Проверка аргументов
if [ $# -ne 2 ]; then
    error "Использование: $0 <тип-проекта> <путь-к-проекту>"
    echo ""
    echo "Доступные типы проектов:"
    echo "  telegram-bot    - Telegram боты на NestJS + Telegraf"
    echo "  web-app         - Веб-приложения"
    echo "  mobile-app      - Мобильные приложения"
    echo "  api-service     - API сервисы"
    echo "  desktop-app     - Десктопные приложения"
    echo ""
    echo "Пример: $0 telegram-bot /path/to/my-bot"
    exit 1
fi

PROJECT_TYPE=$1
PROJECT_PATH=$2

# Проверка существования директории с правилами
RULES_DIR="$RULES_ROOT/$PROJECT_TYPE"
if [ ! -d "$RULES_DIR" ]; then
    error "Директория с правилами для типа '$PROJECT_TYPE' не найдена"
    echo "Доступные типы:"
    ls -d "$RULES_ROOT"/*/ 2>/dev/null | sed 's|.*/||; s|/||' || echo "  (нет доступных типов)"
    exit 1
fi

# Проверка существования проекта
if [ ! -d "$PROJECT_PATH" ]; then
    error "Директория проекта '$PROJECT_PATH' не найдена"
    exit 1
fi

# Проверка, что это проект с Cursor
if [ ! -d "$PROJECT_PATH/.cursor" ]; then
    warning "Директория .cursor не найдена. Создаю..."
    mkdir -p "$PROJECT_PATH/.cursor"
fi

# Создание директории rules если её нет
if [ ! -d "$PROJECT_PATH/.cursor/rules" ]; then
    log "Создаю директорию .cursor/rules"
    mkdir -p "$PROJECT_PATH/.cursor/rules"
fi

# Резервное копирование существующих правил
if [ "$(ls -A "$PROJECT_PATH/.cursor/rules" 2>/dev/null)" ]; then
    BACKUP_DIR="$PROJECT_PATH/.cursor/rules.backup.$(date +%Y%m%d_%H%M%S)"
    log "Создаю резервную копию существующих правил в $BACKUP_DIR"
    cp -r "$PROJECT_PATH/.cursor/rules" "$BACKUP_DIR"
fi

# Копирование правил
log "Копирую правила для типа '$PROJECT_TYPE' в '$PROJECT_PATH/.cursor/rules'"
cp -r "$RULES_DIR"/* "$PROJECT_PATH/.cursor/rules/"

# Проверка результата
if [ $? -eq 0 ]; then
    success "Правила успешно применены!"
    echo ""
    echo "Скопированные файлы:"
    ls -la "$PROJECT_PATH/.cursor/rules/"
    echo ""
    echo "Теперь Cursor AI будет использовать эти правила для вашего проекта."
    echo ""
    echo "Для обновления правил в будущем запустите этот скрипт снова."
    
    if [ -n "$BACKUP_DIR" ]; then
        echo ""
        echo "Резервная копия сохранена в: $BACKUP_DIR"
    fi
else
    error "Ошибка при копировании правил"
    exit 1
fi
