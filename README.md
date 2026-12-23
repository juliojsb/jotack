# Jotack :computer:
[Conky](https://github.com/brndnmtthws/conky) styles for your desktop. I designed them in order to have a general overview of system resources with a clear look and no dependencies from external services or software (like weather APIs, curl...). This way, they are ready to be used “as is” without much hassle and post-configurations.

## Installation

* Install conky using the package manager of your Linux distribution. If using **RHEL** based distro, be sure to have **EPEL** repositories enabled:

```bash
# Debian & based
apt-get install conky-all
# RHEL & based
yum install conky
# OpenSUSE
zypper in conky
# Arch Linux
pacman -S conky
```

* You need conky **1.19 or later**. Check your version with `conky -v`.
* All the styles except *modern* also need a conky with **Lua Cairo** support. In Debian and Ubuntu it is included in the **conky-all** package. To check it, run `conky -v` and look for *Cairo* in the *Lua bindings* section.
* Clone the repository and launch the installer, which shows a menu to choose the style:

```bash
git clone https://github.com/juliojsb/jotack.git
cd jotack
./install.sh
```

## Styles

| Style | Description | Themes |
| --- | --- | --- |
| modern | Flat, the evolution of the original Jotack | dark, light |
| mac | Inspired by macOS, with two layouts: *widgets* and *window* | dark, light |
| materia | Material Design with cards | dark, light |
| vista | Glass panel with dials and glossy bars | |
| dos | Text mode program of the 80s | |
| matrix | Green terminal with falling characters | |
| vaporwave | Sunset over a neon grid | |

### modern
![Alt text](/samples/jotack_modern.png?raw=true "Jotack Modern")

### mac
![Alt text](/samples/jotack_mac.png?raw=true "Jotack Mac")

### materia
![Alt text](/samples/jotack_materia.png?raw=true "Jotack Materia")

### vista, dos, matrix and vaporwave
![Alt text](/samples/jotack_retro.png?raw=true "Jotack Vista, DOS, Matrix and Vaporwave")

## Installer

You can also choose everything from the command line:

```bash
# Install the matrix style and start it now
./install.sh -s matrix

# Light mac style with the window layout, also started with your session
./install.sh -t light -l window -s -a mac

# Install all the styles
./install.sh all

# Uninstall a style
./install.sh -u matrix
```

| Option | Description |
| --- | --- |
| -t | Theme: *dark* or *light* |
| -l | Layout of the mac style: *widgets* or *window* |
| -p | Position, for example *top_left* or *bottom_right* |
| -s | Start the style now, replacing the Jotack style that is running |
| -a | Start the style with your session |
| -u | Uninstall the style |
| -h | Show the help |

The styles are installed in **~/.config/conky**, each one in its own folder. If you install a style again, your settings are kept. Uninstalling a style deletes its folder, including your settings.

If you prefer to install a style manually, copy its folder and launch it. All the styles except *modern* and *mac* also need the **jotack-common** folder next to them:

```bash
mkdir -p ~/.config/conky
cp -r jotack-common jotack-matrix ~/.config/conky/
conky -d -c ~/.config/conky/jotack-matrix/conky.conf
```

## Modifications

Each style has a **settings.lua** file in its folder. Restart conky after changing it.

| Setting | Description | Styles |
| --- | --- | --- |
| theme | *dark* or *light* | modern, mac, materia |
| layout | *widgets* or *window* | mac |
| position | Where to place it in the screen | all |
| mounts | Filesystems to show, if they are mounted | all |
| processes | Number of top processes to list, 0 to hide them | all |
| font | Font to use | all |
| opacity | From 0 to 255 in *modern*, from 0 to 1 in *mac* | modern, mac |
| width | Width in pixels | modern |
| interval | Seconds between frames. Set it to 1 to use less CPU | matrix |
| characters | Characters of the rain | matrix |

The network interface, CPU temperature and battery are detected automatically.

### Fonts

The styles use these fonts if they are installed, and your default font if not:

* *modern* and *mac*: **Inter**
* *materia*: **Roboto**
* *vista*: **Segoe UI**
* *dos* and *matrix*: **DejaVu Sans Mono**. Any other font for these two must be monospaced
* *vaporwave*: **DejaVu Sans**

## Troubleshooting

* **Some warnings about own_window settings when starting** are normal. They are there to support both old and recent versions of conky.
* **The window disappears or doesn't look right in your desktop**: change **own_window_type** from *desktop* to *normal*. It is in the **conky.conf** file of *modern* and *mac*, and in **jotack-common/window.lua** for the rest.
* **There is a black box around the style**: the transparency needs a compositor. Most desktops include one, but with a simple window manager you will need **picom** or similar.

## Original themes

The original themes are still in the **jotack-dark** and **jotack-light** folders, for old versions of conky. Copy the .conkyrc file of the one you prefer into your ~/.conkyrc file.

![Alt text](/samples/jotack_dark.png?raw=true "Original dark Jotack theme")
![Alt text](/samples/jotack_light.png?raw=true "Original light Jotack theme")

Enjoy! :smiley:
