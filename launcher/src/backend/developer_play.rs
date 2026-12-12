//! Account and unsigned-developer policy for CLI Play.
use super::*;

/// [`client`], playing as `who` for this launch only (`play --account`).
pub fn client_as(tag: &str, who: Option<&str>) -> Result<Command, String> {
    client_for_profile(tag, who, None)
}

/// Build a managed command for an instance's local player or a Microsoft account.
pub fn client_for_profile(
    tag: &str,
    who: Option<&str>,
    name: Option<&str>,
) -> Result<Command, String> {
    if let Some(error) = game_architecture_launch_error(tag) {
        return Err(error);
    }
    let local = who.is_none() && (name.is_some() || crate::developer_offline::enabled(tag));
    let session = if local {
        crate::developer_offline::validate_profile(tag, name)?;
        None
    } else {
        play_step("reading the sign-in");
        let hint = |refused: String| format!("{refused} {}", crate::i18n::tr(SIGN_IN_HINT));
        Some(match who {
            None => account::session_for_game(&game_home()).map_err(|refused| {
                // A keyring that didn't answer isn't a missing sign-in (#12179).
                match refused.keyring {
                    Some(why) => why,
                    None => hint(refused.to_string()),
                }
            }),
            Some(who) => account::session_for_game_as(&game_home(), who).map_err(hint),
        }?)
    };
    if let Err(e) = need_prepared(tag) {
        account::discard_unread_sessions();
        return Err(e);
    }
    play_step("checking the game's assets");
    complete_assets(tag);
    if local {
        crate::browser::horizon::sync_copy(&game_home());
    } else {
        crate::browser::horizon::before_play(&game_home());
    }
    let mut cmd = client_command(tag);
    if let Some(session) = session {
        if let Some(file) = session.file {
            cmd.arg("--session-file").arg(file);
        }
        cmd.envs(session.env);
        if let Some(e) = session.offline {
            eprintln!("Playing offline: {e}");
        }
        if let Some(e) = account::take_unsaved() {
            eprintln!("{e}");
        }
    } else {
        crate::developer_offline::mark(&mut cmd, name);
        eprintln!("{}", crate::i18n::tr(crate::developer_offline::NOTICE));
    }
    append_game_args(&mut cmd);
    Ok(cmd)
}
