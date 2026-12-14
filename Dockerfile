FROM debian:bookworm-slim
RUN apt-get update && apt-get install -y --no-install-recommends \
      curl dbus-x11 fcitx5 fcitx5-frontend-gtk3 fcitx5-mozc fonts-noto-cjk \
      mousepad novnc openbox websockify x11vnc xvfb xdotool xclip \
    && rm -rf /var/lib/apt/lists/* \
    && useradd --create-home --uid 1000 demo \
    && install -d -o demo -g demo -m 0700 /run/demo
ENV DISPLAY=:99 XDG_RUNTIME_DIR=/run/demo GTK_IM_MODULE=fcitx QT_IM_MODULE=fcitx XMODIFIERS=@im=fcitx
COPY --chown=demo:demo docker/fcitx5-profile /home/demo/.config/fcitx5/profile
COPY --chmod=0755 docker/demo.sh /usr/local/bin/gimemx-demo
USER demo
EXPOSE 6080
HEALTHCHECK --interval=2s --timeout=3s --retries=10 CMD test -f "$XDG_RUNTIME_DIR/ready" && curl -fsS http://127.0.0.1:6080/vnc.html -o /dev/null
ENTRYPOINT ["dbus-run-session", "--", "/usr/local/bin/gimemx-demo"]
