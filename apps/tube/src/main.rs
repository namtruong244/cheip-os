// SPDX-License-Identifier: GPL-3.0-or-later
use std::{
    env,
    ffi::OsStr,
    process::{Command, Stdio},
};

const HELP: &str = "cheip-tube [--480p|--720p] [--software-output] [HTTPS_YOUTUBE_URL]\n\
                    cheip-tube --doctor\n\
                    With no URL, open the native link dialog. Default: 480p, max 30 fps.";
const BAD_URL: &str = "Paste a public YouTube video link (watch, Shorts, live or youtu.be).";

struct Options {
    height: u16,
    software: bool,
    url: Option<String>,
}

fn canonical(input: &str) -> Result<String, &'static str> {
    let input = input.trim();
    if input.len() > 2048 || input.chars().any(|c| c.is_whitespace() || c.is_control()) {
        return Err(BAD_URL);
    }
    let rest = input.strip_prefix("https://").ok_or(BAD_URL)?;
    let (host, tail) = rest.split_once('/').ok_or(BAD_URL)?;
    let (path, query) = tail
        .split('#')
        .next()
        .unwrap_or("")
        .split_once('?')
        .unwrap_or_else(|| (tail.split('#').next().unwrap_or(""), ""));
    let id = match host.to_ascii_lowercase().as_str() {
        "youtu.be" => path,
        "youtube.com" | "www.youtube.com" | "m.youtube.com" => match path {
            "watch" => {
                let mut ids = query.split('&').filter_map(|pair| pair.strip_prefix("v="));
                let id = ids.next().ok_or(BAD_URL)?;
                if ids.next().is_some() {
                    return Err(BAD_URL);
                }
                id
            }
            _ => path
                .strip_prefix("shorts/")
                .or_else(|| path.strip_prefix("live/"))
                .ok_or(BAD_URL)?,
        },
        _ => return Err(BAD_URL),
    };
    if id.len() != 11
        || !id
            .bytes()
            .all(|c| c.is_ascii_alphanumeric() || c == b'-' || c == b'_')
    {
        return Err(BAD_URL);
    }
    // Reconstruct rather than forwarding input: no playlist or tracking parameters.
    Ok(format!("https://www.youtube.com/watch?v={id}"))
}

fn dialog(title: &str, mode: &str, message: &str) -> Command {
    let mut cmd = Command::new("zenity");
    cmd.args([mode, "--title", title, "--width=310", "--text", message]);
    cmd
}

fn ask_for_url() -> Result<Option<String>, String> {
    let result = dialog("Cheip Tube", "--entry", "Dán link video YouTube công khai.")
        .stderr(Stdio::null())
        .output()
        .map_err(|e| {
            format!("Cannot open the link dialog. Install zenity or pass the link in Terminal: {e}")
        })?;
    if !result.status.success() {
        return if result.status.code() == Some(1) {
            Ok(None)
        } else {
            Err("Link dialog failed. Try giving the URL in Terminal.".into())
        };
    }
    let url = String::from_utf8(result.stdout).map_err(|_| BAD_URL.to_owned())?;
    canonical(&url).map(Some).map_err(str::to_owned)
}

fn format_for(height: u16) -> String {
    format!(
        "bestvideo[height<={height}][fps<=30][vcodec^=avc1]+bestaudio[acodec^=mp4a]/\
         best[height<={height}][fps<=30][vcodec^=avc1]/\
         bestvideo[height<={height}][fps<=30]+bestaudio/best[height<={height}][fps<=30]"
    )
}

fn player(url: &str, options: &Options) -> Command {
    let mut cmd = Command::new("mpv");
    cmd.args([
        "--no-config",
        "--ytdl=yes",
        "--force-window=yes",
        "--hwdec=auto-safe",
        "--network-timeout=20",
        "--cache-secs=8",
        "--title=Cheip Tube",
        "--ytdl-raw-options=ignore-config=,no-playlist=,socket-timeout=15,js-runtimes=node",
    ]);
    if options.software {
        cmd.arg("--vo=wlshm");
    }
    cmd.arg(format!("--ytdl-format={}", format_for(options.height)));
    cmd.args(["--", url]);
    cmd
}

fn doctor() -> bool {
    println!(
        "Cheip Tube {} ({}-{})",
        env!("CARGO_PKG_VERSION"),
        env::consts::OS,
        env::consts::ARCH
    );
    let mut ok = true;
    for command in ["mpv", "yt-dlp", "zenity", "node", "deno"] {
        let (installed, version) = Command::new(command)
            .arg("--version")
            .output()
            .ok()
            .filter(|r| r.status.success())
            .map(|r| {
                (
                    true,
                    String::from_utf8_lossy(&r.stdout)
                        .lines()
                        .next()
                        .unwrap_or("(installed)")
                        .to_owned(),
                )
            })
            .unwrap_or((false, "(not available)".into()));
        if matches!(command, "mpv" | "yt-dlp") {
            ok &= installed;
        }
        println!("{command}: {version}");
    }
    println!("This only checks local programs, not YouTube connectivity or GPU decoding.");
    ok
}

fn parse(args: impl IntoIterator<Item = String>) -> Result<Options, String> {
    let mut out = Options {
        height: 480,
        software: false,
        url: None,
    };
    for arg in args {
        match arg.as_str() {
            "--480p" => out.height = 480,
            "--720p" => out.height = 720,
            "--software-output" => out.software = true,
            _ if arg.starts_with('-') => return Err(format!("Unknown option: {arg}\n{HELP}")),
            _ if out.url.is_none() => out.url = Some(canonical(&arg).map_err(str::to_owned)?),
            _ => return Err("Only one video at a time.".into()),
        }
    }
    Ok(out)
}

fn run(options: &Options) -> Result<(), String> {
    let entered;
    let url = if let Some(ref url) = options.url {
        url
    } else {
        entered = match ask_for_url()? {
            Some(link) => link,
            None => return Ok(()),
        };
        &entered
    };
    let status = player(url, options)
        .status()
        .map_err(|e| format!("Could not start mpv. Check cheip-tube --doctor. {e}"))?;
    if status.success() {
        Ok(())
    } else {
        Err(format!(
            "Video did not open ({status}). Check the link, internet, mpv and current yt-dlp/EJS. Private, restricted and unavailable videos are not supported."
        ))
    }
}

fn main() {
    let mut args = env::args_os().skip(1).collect::<Vec<_>>();
    if args.len() == 1 {
        if args[0] == OsStr::new("--doctor") {
            if !doctor() {
                std::process::exit(1);
            }
            return;
        }
        if args[0] == OsStr::new("--version") {
            println!("cheip-tube {}", env!("CARGO_PKG_VERSION"));
            return;
        }
        if args[0] == OsStr::new("--help") {
            println!("{HELP}");
            return;
        }
    }
    let result = args
        .drain(..)
        .map(|arg| {
            arg.into_string()
                .map_err(|_| "Use a UTF-8 argument.".into())
        })
        .collect::<Result<Vec<String>, String>>()
        .and_then(parse);
    let uses_dialog = result.as_ref().is_ok_and(|o| o.url.is_none());
    if let Err(error) = result.and_then(|o| run(&o)) {
        eprintln!("{error}");
        if uses_dialog {
            let _ = dialog("Cheip Tube", "--error", &error).status();
        }
        std::process::exit(1);
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    const URL: &str = "https://www.youtube.com/watch?v=AbcDef123_-";
    #[test]
    fn strips_tracking_playlist_and_seek_metadata() {
        for input in [
            "https://youtu.be/AbcDef123_-?si=a#b",
            "https://m.youtube.com/watch?list=abc&v=AbcDef123_-&t=6",
            "https://www.youtube.com/shorts/AbcDef123_-",
            "https://youtube.com/live/AbcDef123_-",
        ] {
            assert_eq!(canonical(input), Ok(URL.to_owned()), "{input}");
        }
    }
    #[test]
    fn rejects_anything_except_a_single_public_video_id() {
        for input in [
            "https://youtube.com.evil.example/watch?v=AbcDef123_-",
            "https://youtube.com@evil.example/watch?v=AbcDef123_-",
            "https://youtu.be:80/AbcDef123_-",
            "http://youtu.be/AbcDef123_-",
            "file:///tmp/video",
            "https://youtu.be/AbcDef123_-/foo",
            "https://www.youtube.com/playlist?list=foo",
            "https://www.youtube.com/watch?v=AbcDef123_-&v=12345678901",
            "https://www.youtube.com/watch?v=AbcDef123_!",
            "https://www.youtube.com/watch?v=AbcDef123_-\n--script=foo",
        ] {
            assert!(canonical(input).is_err(), "{input}");
        }
    }
    #[test]
    fn player_limits_both_presets_and_uses_argument_boundary() {
        for (flag, height) in [("--480p", 480), ("--720p", 720)] {
            let opts = parse([flag.into(), URL.into()]).unwrap();
            let cmd = player(opts.url.as_deref().unwrap(), &opts);
            let args = cmd
                .get_args()
                .map(|v| v.to_str().unwrap())
                .collect::<Vec<_>>();
            assert_eq!(cmd.get_program(), "mpv");
            assert!(args.contains(&"--hwdec=auto-safe"));
            assert!(args.contains(&format!("--ytdl-format={}", format_for(height)).as_str()));
            assert_eq!(&args[args.len() - 2..], &["--", URL]);
        }
    }
}
