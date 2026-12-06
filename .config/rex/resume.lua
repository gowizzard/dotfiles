rex.set("resume.trust.ssh", {
  command = { "ssh", rex.match.any },
  flags = {
    ["-A"] = "keep",
    ["-4"] = "keep",
    ["-6"] = "keep",
    ["-p"] = { "keep", values = 1 },
    ["-i"] = { "keep", values = 1 },
    ["-l"] = { "keep", values = 1 },
    ["-J"] = { "keep", values = 1 },
  },
  detect = true,
})
