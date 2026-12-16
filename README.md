<h1 align="center">
    gpio.art
</h1>

<p align="center">
     <i>GPIO pins for Arturo: LEDs, buttons, buzzers & more,<br>on your Raspberry Pi!</i>
     <br><br>
     <img src="https://img.shields.io/github/license/drkameleon/gpio.art?style=for-the-badge">
    <a href="https://github.com/arturo-lang/arturo" style="text-decoration: none; display: inline-block;"><img src="https://img.shields.io/badge/language-Arturo-6A156B.svg?style=for-the-badge" alt="Language"/></a>
</p>

--- 
 
<!--ts-->

* [What does this package do?](#what-does-this-package-do)
* [How do I use it?](#how-do-i-use-it)
   - [Get libgpiod](#get-libgpiod)
   - [Nothing connected yet?](#nothing-connected-yet)
   - [Lights](#lights)
   - [Buttons](#buttons)
   - [Watching](#watching)
   - [Anything else](#anything-else)
   - [Letting go](#letting-go)
   - [libgpiod, as it is](#libgpiod-as-it-is)
   - [When something goes wrong](#when-something-goes-wrong)
* [Examples](#examples)
* [Reference](#reference)
   - [led](#led)
   - [buzzer](#buzzer)
   - [button](#button)
   - [pin](#pin)
   - [watch](#watch)
   - [watchFor](#watchfor)
   - [stop](#stop)
* [Testing](#testing)
* [License](#license)   

<!--te-->
 
---

### What does this package do?

It lets you control whatever is connected to the pins of your Raspberry Pi: turn a light on, find out when somebody presses a button, make some noise.

All of it, with [libgpiod](https://libgpiod.readthedocs.io) - Linux's own library for that - doing the hard work underneath. And all of it, in a way that feels like Arturo.

```arturo
import 'gpio!

light: led 17!
knob: button 27!

knob\pressed -> light\toggle
watch
```

That's it: a button that turns a light on & off.

### How do I use it?

#### Get libgpiod

You'll need a 64-bit system & libgpiod, version **2** or newer:

| System | How |
|---|---|
| Raspberry Pi OS, Debian (13 or newer) | `sudo apt install gpiod` |
| others | your distribution's package (e.g. `libgpiod`) |

> [!TIP]
> If libgpiod is not around - or too old - the very first `import` will tell you. ;-)

Pins go by their GPIO number - `led 17` is *GPIO17* - and not by where they are on the header. To see which one is which, type `pinout` on your Pi.

#### Nothing connected yet?

Your board has a light of its own: the small green one. It's called `'ACT`:

```arturo
import 'gpio!

light: led 'ACT!
light\blink.times: 10 300

watch
light\close
```

(That one belongs to the system: so, run it with `sudo`)

#### Lights

```arturo
light: led 17!

light\on
pause 1`s
light\off
light\toggle

print light\on?
```

A buzzer is the same thing - only louder: `buzzer 22`, and then `on`, `off` or `beep`.

#### Buttons

Connect it between a pin & ground: no resistor needed, the Pi has one inside.

```arturo
knob: button 27!

if knob\pressed? -> print "it's pressed, right now"

knob\pressed -> print "hello!"
knob\released -> print "bye!"
knob\held.for: 2`s -> print "still there?"

watch
```

#### Watching

Saying *what* to do when a button is pressed - or telling a light to `blink` - returns right away. It all happens while we `watch`, which goes on until:

- there's a `stop`
- or there's nothing left that could ever happen (e.g. a light was supposed to blink 3 times - and it did)

```arturo
light\blink.times: 3 200        ; 200 ms on, 200 ms off
watch                           ; ...& once that's over, we go on

knob\pressed -> stop
watch                           ; "press any key to continue"
```

And for a limited time: `watchFor 10`s`.

Nothing gets lost in the meantime: if somebody presses a button while your program is busy with something else, Linux remembers (the last few times) - and you'll find out, as soon as you `watch`.

#### Anything else

A relay, a door sensor, something with a pin that's high or low: `pin`, as it is.

```arturo
relay: pin.output 5!
relay\high
relay\low

door: pin.up 6!
door\rises -> print "open!"
door\falls -> print "closed!"
watch
```

#### Letting go

Pins are yours until your program ends - or until you `close` them.

> [!IMPORTANT]
> On a Raspberry Pi, pins *stay* the way you left them, even when your program is over: a light that was on, is still on. With things that shouldn't be - a motor, a heater - turn them off before you go.

#### libgpiod, as it is

Something that's not a word here? All of libgpiod is there too - every function in `gpiod.h`, with the same name (just in camelCase) & the same arguments, along with its enums - in `gpiod`, once you ask for it:

```arturo
import "gpio/native"!

chip: gpiod\chipOpen "/dev/gpiochip0"
about: gpiod\chipGetInfo chip

print gpiod\chipInfoGetLabel about          ; pinctrl-bcm2835
print gpiod\chipInfoGetNumLines about       ; 54
```

The only ones missing are those that close or free something: that happens on its own (or right away, with `release`).

(`import "gpio/native"` needs Arturo 0.11.1 - or newer)

#### When something goes wrong

Every error is one of these - and they're all there, as soon as you `import 'gpio`:

| Error | When |
|---|---|
| `gpioMissing` | libgpiod is not installed - or it's older than version 2 |
| `gpioBusy` | somebody else is using that pin |
| `gpioFailed` | Linux said no: e.g. your user is not in the `gpio` group |
| `gpioMisused` | a pin that doesn't exist, or one that's been closed |

```arturo
err: try [ led 17 ]

if and? -> error? err
        -> err\kind = gpioBusy -> print "somebody's using it!"
```

### Examples

They're all in [`examples`](examples):

| | What it does | What you need |
|---|---|---|
| `01-own-light.art` | blinks the board's own light | nothing (but `sudo`) |
| `02-morse.art` | says whatever you want, in Morse code | nothing (but `sudo`) |
| `03-blink.art` | the "hello world" of electronics | an LED |
| `04-button.art` | a button that turns a light on & off | an LED, a button |
| `05-traffic-lights.art` | green, until somebody wants to cross | 3 LEDs, a button |
| `06-reaction.art` | how fast are you? | an LED, a button |
| `07-native.art` | every pin on the header, with nothing but libgpiod | nothing |

(with each LED: a resistor, around 330 ohm)

### Reference

#### led

An LED on given pin - or, with a name, one of the board's own (e.g. `'ACT`).

<pre>
<b>led</b> <ins>pin</ins> <i>:integer</i> <i>:literal</i>
</pre>

| Option | Type | Description |
|---|---|---|
| `.lit` | *:logical* | on, from the start |
| `.inverted` | *:logical* | it's on when the pin is low |
| `.chip` | *:string* | it's on that chip, e.g. `"/dev/gpiochip1"` (default: the one with the header's pins) |

| And then | |
|---|---|
| `light\on`, `light\off` | turn it on - or off |
| `light\toggle` | turn it off if it's on, or on if it's off |
| `light\on?` | is it on? |
| `light\blink 500` | so long on, so long off, again and again (in milliseconds - or e.g. `` 2`s ``)<br>`.times: 3` - & stop after that many times |
| `light\close` | let go of it |

#### buzzer

A buzzer on given pin: an *active* one - that is, one that beeps on its own, as soon as it's on.

<pre>
<b>buzzer</b> <ins>pin</ins> <i>:integer</i>
</pre>

Same as an `led` (without `.lit`) - plus:

| | |
|---|---|
| `alarm\beep 200` | beep once, for so long<br>`.times: 3` - or that many times |

#### button

A button between given pin & ground.

<pre>
<b>button</b> <ins>pin</ins> <i>:integer</i>
</pre>

| Option | Type | Description |
|---|---|---|
| `.down` | *:logical* | it's between the pin & 3.3V, instead |
| `.bounce` | *:integer*, *:quantity* | ignore anything shorter than that, in milliseconds: no button is perfect (default: 10) |
| `.chip` | *:string* | it's on that chip (default: the one with the header's pins) |

| And then | |
|---|---|
| `knob\pressed?` | is it pressed, right now? |
| `knob\pressed [...]` | run given block, whenever it's pressed |
| `knob\released [...]` | run given block, whenever it's released |
| `knob\held [...]` | run given block, whenever it's been pressed for a while<br>`` .for: 3`s `` - for how long (default: one second) |
| `knob\close` | let go of it |

#### pin

Given pin, as it is - for anything else.

<pre>
<b>pin</b> <ins>number</ins> <i>:integer</i>
</pre>

| Option | Type | Description |
|---|---|---|
| `.output` | *:logical* | we set it (otherwise: we read it) |
| `.high` | *:logical* | along with `.output`: high, from the start |
| `.up` | *:logical* | high, unless something says otherwise (with a pull-up resistor) |
| `.down` | *:logical* | low, unless something says otherwise (with a pull-down resistor) |
| `.bounce` | *:integer*, *:quantity* | ignore anything shorter than that, in milliseconds (default: 0) |
| `.chip` | *:string* | it's on that chip (default: the one with the header's pins) |

| And then | |
|---|---|
| `door\high?` | is it high? |
| `door\rises [...]`, `door\falls [...]` | run given block, whenever it goes from low to high - or from high to low |
| `relay\high`, `relay\low`, `relay\toggle` | set it (with `.output`) |
| `door\close` | let go of it |

#### watch

Keep an eye on every pin, & do what there is to do - until there's a `stop`, or nothing left that could happen.

<pre>
<b>watch</b>
</pre>

#### watchFor

Same as `watch` - but not for longer than given time (in milliseconds - or e.g. `` 10`s ``).

<pre>
<b>watchFor</b> <ins>time</ins> <i>:integer</i> <i>:quantity</i>
</pre>

#### stop

Stop watching.

<pre>
<b>stop</b>
</pre>

### Testing

No wires needed: Linux has a driver that pretends to be a chip full of pins.

```sh
arturo tests/install.art
sudo modprobe gpio-mockup gpio_mockup_ranges=-1,8
sudo HOME=$HOME arturo tests/check.art
```

<hr/>

### License

MIT License

Copyright (c) 2026 Yanis Zafirópulos

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
