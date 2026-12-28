"""Linux Next guest files. Reuse the release checks from the ModAVD checkout selected by package.py."""

import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import tarfile

# A directory the original Linux updater already inventories, swaps and rolls
# back. The SDK can be external and must never be part of a package update.
GUEST = "ui/flutter/data/engine-next"
KSU_FILES = {"ksuinit", "ksud", "kernelsu.ko"}


def guest_inputs(profile):
    pins = json.loads(Path(__file__).with_name("guest-inputs.json").read_text(encoding="utf-8"))
    # Read file pins from the exact Go profile compiled into this CLI.
    for name in KSU_FILES:
        record = profile["files"][name]
        pin = pins["kernelsu" if name == "kernelsu.ko" else "kernelsu-upstream"]
        if (record["repo"], record["tag"]) != (pin["repo"], pin["tag"]):
            raise ValueError(f"{name}: update the corresponding KernelSU source pin")
        pin["files"][record["asset"]] = record["sha256"]
    return pins


def source_archive(pin, work, sources):
    import package_inputs

    repo = work / "source"
    package_inputs.fetch_commit("https://github.com/" + pin["repo"] + ".git", pin["commit"], repo)
    name = pin["repo"].split("/")[1] + "-" + pin["tag"]
    subprocess.run(["git", "-C", repo, "archive", "--format=tar.gz", f"--prefix={name}/",
                    "-o", sources / (name + ".tar.gz"), pin["commit"]], check=True)
    return repo


def stage_digitalis(pin, work, root, sources):
    import component_pins
    import digitalis_component as digitalis
    import package_inputs

    repo = source_archive(pin, work, sources)
    if package_inputs.git(repo, "show", "HEAD:VERSION").decode().strip() != pin["tag"].removeprefix("v"):
        raise ValueError("Digitalis source version differs from the pinned release")
    sums = package_inputs.git(repo, "show", "HEAD:SHA256SUMS")
    name, outer = component_pins.required_names("digitalis", pin["tag"])
    sha = component_pins.digitalis_outer_sum(work / outer, name)
    with digitalis.checked_zip(work / name, sha) as archive:
        verified = digitalis.inspect(archive, hashlib.sha256(sums).hexdigest())
        dest = root / GUEST / "digitalis"
        for path in verified["files"]:
            target = dest / path
            target.parent.mkdir(parents=True, exist_ok=True)
            with archive.open(path) as src, target.open("xb") as out:
                shutil.copyfileobj(src, out)
    shutil.copyfile(dest / "SOURCES.json", sources / "Digitalis-SOURCES.json")


def stage_kernelsu(profile, pins, work, root, sources):
    import release_tools

    repo = source_archive(pins["kernelsu"], work / "kernelsu", sources)
    ko = profile["files"]["kernelsu.ko"]
    expected = release_tools.kernelsu_target_pin(repo, pins["kernelsu"]["commit"], ko["asset"], profile)
    if expected != (ko["size"], ko["sha256"]):
        raise ValueError("KernelSU targets.json differs from the CLI module pin")
    archive = f"KernelSU-v{profile['version']}.tar.gz"
    shutil.copyfile(work / "kernelsu-upstream" / archive, sources / archive)
    shutil.copyfile(work / "kernelsu/a17-api37-6.12.env", sources / "a17-api37-6.12.env")
    # Read the two license texts only. The original source archive ships intact.
    with tarfile.open(sources / archive, "r:gz") as src:
        prefix = src.next().name.split("/")[0]
        texts = {name: src.extractfile(prefix + path).read() for name, path in
                 (("GPL-3.0.txt", "/LICENSE"), ("GPL-2.0-only.txt", "/kernel/LICENSE"))}
    release_tools.check_ksu_licenses(texts)
    directory = f"{GUEST}/kernelsu/{profile['version']}/{profile['kmi']}"
    files = {name: profile["files"][name] for name in KSU_FILES}
    notice, _ = release_tools.ksu_notices({**profile, "files": files, "directory": directory})
    texts["KernelSU-NOTICE.txt"] = notice.encode("utf-8")
    for name, data in texts.items():
        with (root / "LICENSES" / name).open("xb") as out:
            out.write(data)
    dest = root / directory
    dest.mkdir(parents=True)
    for name, record in files.items():
        group = "kernelsu" if name == "kernelsu.ko" else "kernelsu-upstream"
        shutil.copyfile(work / group / record["asset"], dest / name)
        release_tools.check_ksu_file(dest / name, record)


def stage(repo, commit, work, root, sources):
    import package_inputs
    import release_tools

    profile = release_tools.next_ksu_profile(repo, commit)
    pins = guest_inputs(profile)
    package_inputs.download(pins, work)
    stage_digitalis(pins["digitalis"], work / "digitalis", root, sources)
    stage_kernelsu(profile, pins, work, root, sources)
    return pins, {"digitalis": pins["digitalis"]["tag"].removeprefix("v"), "kernelsu": profile["version"]}


def components(versions, files):
    result = {}
    for name in ("digitalis", "kernelsu"):
        prefix = f"{GUEST}/{name}/"
        entries = {path: info for path, info in files.items() if path.startswith(prefix)}
        required = ({"SHA256SUMS", "system/lib64/libberberis_arm64.so",
                     "system/bin/berberis_program_runner_binfmt_misc_arm64"} if name == "digitalis" else KSU_FILES)
        names = {path.removeprefix(prefix) if name == "digitalis" else Path(path).name for path in entries}
        if not required <= names:
            raise ValueError(f"Incomplete {name} package")
        result[name] = {"version": versions[name], "files": entries}
    return result
