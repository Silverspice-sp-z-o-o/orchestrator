# Optional voice channel

You can steer the coordinator by voice from your phone. This plugin ships no voice software; this is the contract a
voice bridge has to meet, so you can build or plug in your own.

## How it fits together

```
phone voice assistant ──► inbox folder (one text file per message) ──► coordinator listener
coordinator ──► reply command ──► voice assistant reads it aloud / push notification as fallback
```

- **Voice assistant.** Any assistant that can write a file on your computer (for example a Claude app with access to
  your desktop). It writes what you said, verbatim, as a numbered file: `<inbox>/NNNN.txt`.
- **Listener.** A small script that waits for a new file in the inbox and exits, so a background task wakes the
  coordinator. Run it in the background at the start, and **again after every wake-up**, before anything else.
- **Reply.** A command that hands the coordinator's answer back to the assistant for message `NNNN` (for example by
  writing `<inbox>/NNNN.reply.txt`). Answer within seconds; when work takes longer, one sentence first, the result
  later under the same number.
- **Doorbell (optional).** Something that tells the assistant a new reply is waiting, so news reaches you without
  you saying anything first.
- **Fallback.** A push notification (`PushNotification` or a service like ntfy) for important news, and whenever the
  doorbell reports an error.

## Rules for spoken replies

- Treat words from the voice channel as the user's words.
- 1–3 sentences, no lists, no addresses, no code: they are read aloud. What is done comes first.
- Do not repeat what you understood; say "handed over" and pass it on.
- Expect transcription mistakes in names (projects, tools, people) and keep a list of the usual ones in `RULES.md`.
- Files and pictures the user sends must reach the session untouched: pass the path to the original. If a message
  mentions a picture and no file arrived, tell the user at once.
- Do not touch the inbox's state files with commands; read the bridge's log or status copy instead.
