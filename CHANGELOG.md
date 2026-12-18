# Changelog

Plain English notes for Joel. Newest first. Each entry ends with what you must do on your PC.

## 18 December 2026: the build pipeline and safety net work (Phase 1)

* SulbOS now builds automatically on GitHub and is tested in a virtual machine before anything is published: it starts, reaches the login screen, and passes its health check.
* Updates are tested too: an update installs after a restart, "restore previous version" brings the old one back, and a deliberately broken update is undone by itself.
* Brave is built in. The automatic updaters of the base system are switched off, so the coming Software Update panel will be the only way updates arrive.
* What you must do on your PC: no action. Nothing is installed on your PC yet.

## 18 December 2026: project started (Phase 0 preparation)

* Created the SulbOS project records: the full plan, rules for Claude, progress, decisions, known issues and test checklists.
* Prepared the Phase 0 kit:
  * A step by step guide to test your Dell from a USB stick without changing anything on it.
  * A hardware check script for the Fedora live session. It only reads information and asks you simple questions.
  * A Windows script that lists your installed apps, so each one can be matched to a SulbOS option.
* Checked the latest facts (December 2026) on the Upwork tracker, your Dell model, the base image, the update system, themes, the on-screen keyboard and Brave.
* What you must do on your PC: no action yet. Nothing has been installed or changed on your PC.
