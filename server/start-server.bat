@echo off
cd /d D:\xixiangfeng_rebuild\server
set XXF_ADDR=0.0.0.0:8080
set XXF_GAME_HOST=192.168.2.11
start "xxf-server" /min cmd /c "xixiangfeng-server.exe 1>>run.out.log 2>>run.err.log"
