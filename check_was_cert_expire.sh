#!/bin/bash

SEARCH_PATH="/opt/IBM/WebSphere/AppServer/profiles"
PWD="WebAS"

# 取得匹配年份 (26, 27, 2026, 2027)
Y1=$(date +%y)
Y2=$(date -d "+1 year" +%y)
Y3=$(date +%Y)
Y4=$(date -d "+1 year" +%Y)

echo "---------------------------------------------------------------"
echo "開始掃描一年內會過期的憑證資訊..."
echo "---------------------------------------------------------------"

find "$SEARCH_PATH" -name "*.p12" | while read -r p12_file; do
    
    # 執行 keytool 並取得詳細資訊
    RESULT=$(keytool -list -v -keystore "$p12_file" -storetype PKCS12 -storepass "$PWD" 2>/dev/null)
    
    if [ $? -eq 0 ]; then
        # 1. 將 p12_file 路徑透過 -v filepath="$p12_file" 傳給 awk
        echo "$RESULT" | awk -v y1="$Y1" -v y2="$Y2" -v y3="$Y3" -v y4="$Y4" -v filepath="$p12_file" '
            /^Alias name:/ {alias=$0} 
            /^Owner:/ {owner=$0} 
            /^Issuer:/ {issuer=$0} 
            /^Valid from:/ {
                full_line = $0;
                expiry_part = full_line;
                # 只保留 until: 之後的內容
                sub(/.*until: /, "", expiry_part); 
                
                # 判斷到期日是否匹配目標年份
                if (expiry_part ~ y1 || expiry_part ~ y2 || expiry_part ~ y3 || expiry_part ~ y4) {
                    print "[!] 偵測到即將過期憑證"
                    print "    檔案路徑: " filepath;  # <-- 在這裡印出檔案資訊
                    print "    " alias;
                    print "    " owner;
                    print "    " issuer;
                    print "    " full_line;
                    print "    ---------------------------------------------------"
                }
            }'
    fi
done

echo "掃描完成。"