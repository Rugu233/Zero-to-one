#!/bin/bash
# ============================================================
# README 编辑 & 推送脚本
# 仅限于 zero-to-one 文件夹内的 README 文件
# ============================================================

set -e

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$REPO_DIR"

# 颜色
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo -e "${CYAN}============================================${NC}"
echo -e "${CYAN}   zero-to-one README 编辑 & 推送工具${NC}"
echo -e "${CYAN}============================================${NC}"
echo ""

# --------------------------------------------------
# Step 1: 扫描所有 README 文件
# --------------------------------------------------
echo -e "${YELLOW}正在扫描 README 文件...${NC}"
echo ""

# 用数组存储所有 README 文件路径（相对于仓库根目录）
mapfile -t README_FILES < <(find . -type f -name "README.md" | sort)

if [ ${#README_FILES[@]} -eq 0 ]; then
    echo -e "${RED}错误：未找到任何 README.md 文件！${NC}"
    exit 1
fi

# --------------------------------------------------
# Step 2: 显示菜单让用户选择
# --------------------------------------------------
echo -e "${GREEN}找到以下 README 文件：${NC}"
echo ""

for i in "${!README_FILES[@]}"; do
    FILE="${README_FILES[$i]}"
    # 去掉开头的 ./
    DISPLAY_NAME="${FILE#./}"
    # 获取文件夹名
    FOLDER=$(dirname "$DISPLAY_NAME")
    if [ "$FOLDER" = "." ]; then
        FOLDER="(根目录)"
    fi
    # 获取文件大小和行数
    SIZE=$(wc -c < "$FILE" | tr -d ' ')
    LINES=$(wc -l < "$FILE" | tr -d ' ')
    printf "  ${CYAN}[%d]${NC} %-30s ${YELLOW}%s${NC}  ${GREEN}(%d 行, %d 字节)${NC}\n" \
        "$((i + 1))" "$DISPLAY_NAME" "$FOLDER" "$LINES" "$SIZE"
done

echo ""
read -r -p "$(echo -e "${CYAN}请选择要编辑的文件 [1-${#README_FILES[@]}]：${NC}")" CHOICE

# 验证输入
if ! [[ "$CHOICE" =~ ^[0-9]+$ ]] || [ "$CHOICE" -lt 1 ] || [ "$CHOICE" -gt "${#README_FILES[@]}" ]; then
    echo -e "${RED}无效选择！请输入 1-${#README_FILES[@]} 之间的数字。${NC}"
    exit 1
fi

SELECTED_FILE="${README_FILES[$((CHOICE - 1))]}"
DISPLAY_NAME="${SELECTED_FILE#./}"
echo ""
echo -e "${GREEN}已选择：${DISPLAY_NAME}${NC}"
echo ""

# --------------------------------------------------
# Step 3: 选择操作模式
# --------------------------------------------------
echo -e "${YELLOW}请选择操作模式：${NC}"
echo "  [1] 使用默认编辑器打开文件（手动编辑）"
echo "  [2] 直接在终端中查看当前内容"
echo "  [3] 快速追加内容（在文件末尾添加文字）"
echo "  [4] 完全替换文件内容"
echo ""

read -r -p "$(echo -e "${CYAN}请选择 [1-4]：${NC}")" MODE

case $MODE in
    1)
        echo -e "${GREEN}正在打开编辑器...${NC}"
        # 使用 Windows 记事本（避免 VS Code 编码问题）
        notepad "$SELECTED_FILE"
        echo -e "${GREEN}编辑器已关闭。${NC}"
        ;;

    2)
        echo ""
        echo -e "${CYAN}========== 当前内容 ==========${NC}"
        cat -n "$SELECTED_FILE"
        echo -e "${CYAN}==============================${NC}"
        echo ""
        read -r -p "$(echo -e "${YELLOW}是否要编辑此文件？(y/n)：${NC}")" EDIT_NOW
        if [ "$EDIT_NOW" = "y" ] || [ "$EDIT_NOW" = "Y" ]; then
            notepad "$SELECTED_FILE"
            echo -e "${GREEN}编辑器已关闭。${NC}"
        else
            echo -e "${YELLOW}跳过编辑，直接提交？${NC}"
            read -r -p "$(echo -e "${CYAN}是否提交当前内容？(y/n)：${NC}")" COMMIT_ANYWAY
            if [ "$COMMIT_ANYWAY" != "y" ] && [ "$COMMIT_ANYWAY" != "Y" ]; then
                echo -e "${RED}已取消。${NC}"
                exit 0
            fi
        fi
        ;;

    3)
        echo ""
        echo -e "${YELLOW}请输入要追加的内容（输入完成后按 Ctrl+D 结束）：${NC}"
        APPEND_CONTENT=$(cat)
        if [ -n "$APPEND_CONTENT" ]; then
            echo "" >> "$SELECTED_FILE"
            echo "$APPEND_CONTENT" >> "$SELECTED_FILE"
            echo -e "${GREEN}内容已追加！${NC}"
        else
            echo -e "${YELLOW}未输入任何内容，跳过。${NC}"
        fi
        ;;

    4)
        echo ""
        echo -e "${YELLOW}请输入新内容（输入完成后按 Ctrl+D 结束）：${NC}"
        NEW_CONTENT=$(cat)
        if [ -n "$NEW_CONTENT" ]; then
            echo "$NEW_CONTENT" > "$SELECTED_FILE"
            echo -e "${GREEN}文件内容已替换！${NC}"
        else
            echo -e "${YELLOW}未输入任何内容，跳过。${NC}"
        fi
        ;;

    *)
        echo -e "${RED}无效选择！${NC}"
        exit 1
        ;;
esac

# --------------------------------------------------
# Step 4: 显示变更预览
# --------------------------------------------------
echo ""
echo -e "${YELLOW}========== 变更预览 ==========${NC}"
git diff "$SELECTED_FILE" || true
echo -e "${YELLOW}==============================${NC}"
echo ""

# --------------------------------------------------
# Step 5: 确认提交信息
# --------------------------------------------------
FOLDER_NAME=$(dirname "${SELECTED_FILE#./}")
if [ "$FOLDER_NAME" = "." ]; then
    FOLDER_NAME="根目录"
fi

echo -e "${YELLOW}当前文件夹：${FOLDER_NAME}${NC}"
read -r -p "$(echo -e "${CYAN}请输入 commit 信息（直接回车使用默认）：${NC}")" COMMIT_MSG

if [ -z "$COMMIT_MSG" ]; then
    COMMIT_MSG="docs: 更新 ${DISPLAY_NAME}"
fi

# --------------------------------------------------
# Step 6: 确认推送
# --------------------------------------------------
echo ""
echo -e "${YELLOW}即将执行：${NC}"
echo -e "  git add \"${SELECTED_FILE}\""
echo -e "  git commit -m \"${COMMIT_MSG}\""
echo -e "  git push origin main"
echo ""

read -r -p "$(echo -e "${CYAN}确认推送？(y/n)：${NC}")" CONFIRM

if [ "$CONFIRM" != "y" ] && [ "$CONFIRM" != "Y" ]; then
    echo -e "${RED}已取消推送。文件修改已保留在本地。${NC}"
    echo ""
    read -r -p "按回车键退出..."
    exit 0
fi

# --------------------------------------------------
# Step 7: 提交并推送
# --------------------------------------------------
echo ""
echo -e "${GREEN}正在提交...${NC}"
git add "$SELECTED_FILE"
git commit -m "$COMMIT_MSG"

echo -e "${GREEN}正在同步远程仓库...${NC}"
git pull --rebase --autostash origin main

echo -e "${GREEN}正在推送到 GitHub...${NC}"
git push origin main

echo ""
echo -e "${GREEN}============================================${NC}"
echo -e "${GREEN}  ✓ 完成！${DISPLAY_NAME} 已推送到 GitHub${NC}"
echo -e "${GREEN}============================================${NC}"
echo ""
read -r -p "按回车键退出..."
