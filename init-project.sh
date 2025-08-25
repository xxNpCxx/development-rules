#!/bin/bash

# 🌟 Интерактивная настройка нового проекта с применением правил
# Использование: ./init-project.sh

set -e

# Цвета
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log() { echo -e "${BLUE}[INFO]${NC} $1"; }
success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
warning() { echo -e "${YELLOW}[WARNING]${NC} $1"; }
error() { echo -e "${RED}[ERROR]${NC} $1"; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Проверка наличия скрипта применения правил
if [ ! -f "$SCRIPT_DIR/apply-rules.sh" ]; then
    error "Не найден $SCRIPT_DIR/apply-rules.sh"
    exit 1
fi

echo ""
echo "🚀 Мастер настройки нового проекта"
echo ""

# Шаг 1: выбор типа проекта на основе доступных директорий-правил
AVAILABLE_TYPES=()
while IFS= read -r -d '' dir; do
    base="$(basename "$dir")"
    # В каталогах с правилами обычно есть файлы .md/.mdc — проверим наличие
    if ls "$dir"/*.md* >/dev/null 2>&1; then
        AVAILABLE_TYPES+=("$base")
    fi
done < <(find "$SCRIPT_DIR" -maxdepth 1 -type d -not -path "$SCRIPT_DIR" -not -name ".*" -print0)

if [ ${#AVAILABLE_TYPES[@]} -eq 0 ]; then
    error "Не найдены директории с правилами в $SCRIPT_DIR"
    exit 1
fi

echo "Доступные типы проектов:"
for i in "${!AVAILABLE_TYPES[@]}"; do
    idx=$((i+1))
    echo "  $idx) ${AVAILABLE_TYPES[$i]}"
done

read -p "Выберите тип (число): " TYPE_INDEX
if ! [[ "$TYPE_INDEX" =~ ^[0-9]+$ ]]; then
    error "Нужно ввести число"
    exit 1
fi

TYPE_INDEX=$((TYPE_INDEX-1))
if [ "$TYPE_INDEX" -lt 0 ] || [ "$TYPE_INDEX" -ge ${#AVAILABLE_TYPES[@]} ]; then
    error "Некорректный номер типа"
    exit 1
fi

PROJECT_TYPE="${AVAILABLE_TYPES[$TYPE_INDEX]}"
log "Выбран тип: $PROJECT_TYPE"

# Шаг 2: имя проекта и путь
DEFAULT_PROJECT_NAME="$PROJECT_TYPE-project"
read -p "Введите имя проекта [${DEFAULT_PROJECT_NAME}]: " PROJECT_NAME
PROJECT_NAME=${PROJECT_NAME:-$DEFAULT_PROJECT_NAME}

DEFAULT_TARGET_DIR="$HOME/Projects/$PROJECT_NAME"
read -p "Введите путь к каталогу проекта [${DEFAULT_TARGET_DIR}]: " PROJECT_PATH
PROJECT_PATH=${PROJECT_PATH:-$DEFAULT_TARGET_DIR}

# Создание каталога проекта при необходимости
if [ -d "$PROJECT_PATH" ]; then
    warning "Каталог уже существует: $PROJECT_PATH"
    read -p "Продолжить и использовать существующий каталог? [y/N]: " CONT
    if [[ ! "$CONT" =~ ^[Yy]$ ]]; then
        error "Операция отменена"
        exit 1
    fi
else
    log "Создаю каталог проекта: $PROJECT_PATH"
    mkdir -p "$PROJECT_PATH"
fi

# Шаг 3: инициализация git (опционально)
read -p "Инициализировать git в проекте? [Y/n]: " INIT_GIT
INIT_GIT=${INIT_GIT:-Y}
if [[ "$INIT_GIT" =~ ^[Yy]$ ]]; then
    if [ ! -d "$PROJECT_PATH/.git" ]; then
        (cd "$PROJECT_PATH" && git init >/dev/null 2>&1 || true)
        success "Git инициализирован (если был доступен)"
    else
        warning ".git уже существует, пропускаю"
    fi
fi

# Шаг 4: применение правил
log "Применяю правила ($PROJECT_TYPE) к $PROJECT_PATH"
"$SCRIPT_DIR/apply-rules.sh" "$PROJECT_TYPE" "$PROJECT_PATH"

# Шаг 5: Доп. шаблон для telegram-bot (опционально)
if [ "$PROJECT_TYPE" = "telegram-bot" ]; then
    echo ""
    read -p "Сгенерировать минимальный шаблон Telegram-бота (TypeScript + Telegraf)? [Y/n]: " GEN_TG
    GEN_TG=${GEN_TG:-Y}
    if [[ "$GEN_TG" =~ ^[Yy]$ ]]; then
        log "Генерирую структуру проекта"
        mkdir -p "$PROJECT_PATH/src"

        # .gitignore
        if [ ! -f "$PROJECT_PATH/.gitignore" ]; then
            cat > "$PROJECT_PATH/.gitignore" <<'EOF'
node_modules
.env
dist
.DS_Store
EOF
        fi

        # package.json (если отсутствует)
        if [ ! -f "$PROJECT_PATH/package.json" ]; then
            cat > "$PROJECT_PATH/package.json" <<EOF
{
  "name": "${PROJECT_NAME}",
  "version": "0.1.0",
  "private": true,
  "type": "module",
  "scripts": {
    "dev": "nodemon --watch src --exec ts-node src/bot.ts",
    "start": "node dist/bot.js",
    "build": "tsc"
  },
  "engines": {
    "node": ">=18"
  }
}
EOF
        fi

        # tsconfig.json
        if [ ! -f "$PROJECT_PATH/tsconfig.json" ]; then
            cat > "$PROJECT_PATH/tsconfig.json" <<'EOF'
{
  "compilerOptions": {
    "target": "ES2020",
    "module": "ES2020",
    "moduleResolution": "Node",
    "outDir": "dist",
    "rootDir": "src",
    "strict": true,
    "esModuleInterop": true,
    "skipLibCheck": true,
    "forceConsistentCasingInFileNames": true
  },
  "include": ["src"]
}
EOF
        fi

        # .env.example согласно правилам
        if [ ! -f "$PROJECT_PATH/.env.example" ]; then
            cat > "$PROJECT_PATH/.env.example" <<'EOF'
TELEGRAM_BOT_TOKEN=
ADMIN_USER_ID=
DATABASE_URL=
WEBHOOK_URL=
PORT=3000
EOF
        fi

        # src/bot.ts — минимальный шаблон с соблюдением правил безопасности
        if [ ! -f "$PROJECT_PATH/src/bot.ts" ]; then
            cat > "$PROJECT_PATH/src/bot.ts" <<'EOF'
import 'dotenv/config';
import { Telegraf } from 'telegraf';

const { TELEGRAM_BOT_TOKEN, ADMIN_USER_ID, WEBHOOK_URL, PORT } = process.env;

if (!TELEGRAM_BOT_TOKEN) {
  throw new Error('TELEGRAM_BOT_TOKEN не задан в окружении');
}

const bot = new Telegraf(TELEGRAM_BOT_TOKEN);

// Обработка ошибок согласно правилам
bot.catch(async (err, ctx) => {
  try {
    console.error('Ошибка:', err);
    await ctx.reply('❌ Произошла ошибка');
  } catch {}
});

// Пример проверки администратора
function isAdmin(userId?: number): boolean {
  if (!userId || !ADMIN_USER_ID) return false;
  return String(userId) === String(ADMIN_USER_ID);
}

bot.start(async (ctx) => {
  const userId = ctx.from?.id;
  const adminMark = isAdmin(userId) ? ' (admin)' : '';
  await ctx.reply(`👋 Привет, ${ctx.from?.first_name || 'друг'}${adminMark}!`);
});

bot.on('text', async (ctx) => {
  // Здесь можно отправлять клавиатуры, но не смешивайте inline и reply — отправляйте отдельными сообщениями
  await ctx.reply('✅ Сообщение получено');
});

async function bootstrap() {
  if (!WEBHOOK_URL) {
    console.warn('WEBHOOK_URL не задан. Запуск в режиме long polling.');
    await bot.launch();
    console.log('Bot started (polling)');
    return;
  }

  const path = '/webhook';
  const port = Number(PORT || 3000);

  // Установка вебхука согласно правилам
  await bot.telegram.setWebhook(`${WEBHOOK_URL}${path}`);

  // Встроенный HTTP-сервер для приёма вебхука (Telegraf)
  bot.startWebhook(path, undefined, port);
  console.log(`Bot started (webhook): ${WEBHOOK_URL}${path} on :${port}`);
}

bootstrap().catch((e) => {
  console.error('Fatal error:', e);
  process.exit(1);
});
EOF
        fi

        # Предложить установить зависимости
        echo ""
        read -p "Установить npm-зависимости сейчас (telegraf, dotenv, typescript и пр.)? [Y/n]: " INSTALL_DEPS
        INSTALL_DEPS=${INSTALL_DEPS:-Y}
        if [[ "$INSTALL_DEPS" =~ ^[Yy]$ ]]; then
            (
                cd "$PROJECT_PATH" && \
                (command -v npm >/dev/null 2>&1 || { warning "npm не найден, пропускаю установку"; exit 0; }) && \
                npm init -y >/dev/null 2>&1 && \
                npm i telegraf dotenv >/dev/null 2>&1 && \
                npm i -D typescript ts-node nodemon @types/node >/dev/null 2>&1 || true
            )
            success "Зависимости установлены (если npm был доступен)"
        fi
    fi
fi

echo ""
success "Проект подготовлен: $PROJECT_PATH"
echo ""
echo "Дальше:\n- Настройте переменные окружения (.env на основе .env.example)\n- Запустите: npm run dev (для polling) или настройте WEBHOOK_URL"




