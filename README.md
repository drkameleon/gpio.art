<h1 align="center">
    gpio.art
</h1>

<p align="center">
     <i>Raspberry Pi GPIO for Arturo: LEDs, buttons,<br>motors, servos, sensors & more!</i>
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
   - [Events](#events)
   - [Watching](#watching)
   - [Dimming things](#dimming-things)
   - [Moving things](#moving-things)
   - [Knobs & distances](#knobs--distances)
   - [Anything else](#anything-else)
   - [Letting go](#letting-go)
   - [libgpiod, as it is](#libgpiod-as-it-is)
   - [When something goes wrong](#when-something-goes-wrong)
* [Examples](#examples)
* [Reference](#reference)
   - [led](#led)
   - [buzzer](#buzzer)
   - [motor](#motor)
   - [servo](#servo)
   - [button](#button)
   - [dial](#dial)
   - [sonar](#sonar)
   - [pin](#pin)
   - [watch](#watch)
   - [watchFor](#watchfor)
   - [stop](#stop)
* [Testing](#testing)
* [License](#license)   

<!--te-->
 
---

### What does this package do?

It lets you control whatever is connected to the pins of your Raspberry Pi: turn a light on, find out when somebody presses a button, move a servo, measure how far things are.

All of it, with [libgpiod](https://libgpiod.readthedocs.io) - Linux's own library for that - doing the hard work underneath. And all of it, in a way that feels like Arturo.

```arturo
import 'gpio!

light: led 17!
knob: button 27!

on knob\pressed -> light\toggle
watch
```

That's it: a button that turns a light on & off.

### How do I use it?

#### Get libgpiod

You'll need Arturo **0.11.1** (or newer), a 64-bit system - & libgpiod, version **2** (or newer):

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

on knob\pressed -> print "hello!"
on knob\released -> print "bye!"
on knob\held 2`s -> print "still there?"

watch
```

#### Events

`knob\pressed`, `knob\released` & co. are Arturo's own events: so, whatever you can do with any event, you can do with these.

```arturo
on knob\pressed -> light\toggle         ; every time
on.once knob\pressed -> print "hi!"     ; just the first time
on knob\held 1`s -> print "1 second"    ; as many of them as you like
on knob\held 5`s -> print "5 seconds!"

off knob\pressed                        ; that's enough: nothing will happen anymore
```

| Event | When |
|---|---|
| `knob\pressed` | a [button](#button) is pressed |
| `knob\released` | ...& released |
| `` knob\held 2`s `` | ...or it's been pressed for that long |
| `volume\clockwise` | a [dial](#dial) is turned, one step clockwise |
| `volume\counterclockwise` | ...or counterclockwise |
| `door\rises` | a [pin](#pin) goes from low to high |
| `door\falls` | ...or from high to low |

They're handled one at a time, in the order they happened: if a handler takes a while, the next one waits for its turn. And if there's an error in one of them, you'll see it - but the rest goes on.

#### Watching

Saying *what* to do when a button is pressed - or telling a light to `blink` - returns right away. It all happens while we `watch`, which goes on until:

- there's a `stop`
- or there's nothing left that could ever happen (e.g. a light was supposed to blink 3 times - and it did. Or nobody's listening anymore: it was `on.once` - & it's been)

```arturo
light\blink.times: 3 200        ; 200 ms on, 200 ms off
watch                           ; ...& once that's over, we go on

on.once knob\pressed -> print "let's go!"
watch                           ; ...until somebody presses it
```

And for a limited time: `watchFor 10`s`.

Any other event works too, while we `watch` - e.g. a task that's done, or somebody hitting Ctrl-C:

```arturo
on CtrlC -> wheel\halt          ; don't leave it running!
```

Nothing gets lost in the meantime: if somebody presses a button while your program is busy with something else, Linux remembers (the last few times) - and you'll find out, as soon as you `watch`.

#### Dimming things

On its own, a pin is either on or off. For anything in between, Linux can turn it on & off so fast that nobody notices (that's called "PWM"). It's really precise, & it goes on by itself - but it has to be told which pins to do that for:

```sh
sudo dtoverlay pwm-gpio gpio=18         # until the next reboot
```

...or, for good, with a line in `/boot/firmware/config.txt`: `dtoverlay=pwm-gpio,gpio=18`

And then:

```arturo
light: led 18!
light\dim 30                    ; 30%
light\pulse 3`s                 ; slowly on, slowly off...
watch
```

If you forget, the error will tell you. ;-)

With three of those pins, & an LED that has three in one, you can have any color:

```arturo
lamp: led.rgb [17 22 18]!
lamp\color #orange
lamp\dim 50
```

(other than that, it's an LED like the rest: it can `blink`, `pulse`...)

#### Moving things

A servo goes to a given angle - & stays there (that one needs PWM too, always):

```arturo
arm: servo 18!
arm\turn 45
```

A motor just goes round & round. It can't be connected to your Pi directly: it'd need way too much power. So, there has to be a driver in between (L298N, L293D, DRV8833...) - with one pin for each way:

```arturo
wheel: motor 23 24!
wheel\forward
pause 2`s
wheel\halt

wheel\go 40                     ; not that fast (with PWM)
wheel\go neg 40                 ; ...& the other way round
```

#### Knobs & distances

One of those knobs that turn & turn (a "rotary encoder"):

```arturo
volume: 5

knob: dial 5 6!
on knob\clockwise [ volume: volume + 1 ]
on knob\counterclockwise [ volume: volume - 1 ]
watch
```

And a sensor that measures how far things are, with sound (HC-SR04):

```arturo
eyes: sonar 23 24!
print eyes\distance             ; 34.2 cm
```

> [!WARNING]
> An HC-SR04 answers with 5V - & your Pi's pins can only take 3.3V: so, there have to be two resistors between its echo pin & yours (a "voltage divider").

#### Anything else

A relay, a door or motion sensor, something with a pin that's high or low: `pin`, as it is.

```arturo
relay: pin.output 5!
relay\high
relay\low

door: pin.up 6!
on door\rises -> print "open!"
on door\falls -> print "closed!"
watch
```

#### Letting go

Pins are yours until your program ends - or until you `close` them.

> [!IMPORTANT]
> On a Raspberry Pi, pins *stay* the way you left them, even when your program is over: a light that was on, is still on. With things that shouldn't be - a motor, a heater - turn them off before you go - even if it's with Ctrl-C: `on CtrlC -> wheel\halt`.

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

#### When something goes wrong

Every error is one of these - and they're all there, as soon as you `import 'gpio`:

| Error | When |
|---|---|
| `gpioMissing` | libgpiod is not installed - or it's older than version 2 |
| `gpioBusy` | somebody else is using that pin |
| `gpioFailed` | Linux said no: e.g. your user is not in the `gpio` group, or there's no PWM for that pin |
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
| `01-morse.art` | says whatever you want, in Morse code | nothing: it's the board's own light (with `sudo`) |
| `02-traffic-lights.art` | green, until somebody wants to cross | 3 LEDs, a button, a buzzer |
| `03-mood-lamp.art` | a lamp of any color: turn the knob to change it | an RGB LED, a rotary encoder - with PWM |
| `04-duel.art` | two players: who's the fastest? | an LED, 2 buttons, a buzzer |
| `05-alarm.art` | a burglar alarm | a motion sensor, a door sensor, a buzzer, a button |
| `06-safe.art` | three numbers - & if they're the right ones, it opens | a rotary encoder, a servo, a buzzer - with PWM |
| `07-robot.art` | goes wherever it wants, without bumping into things | 2 motors, a distance sensor, a button |
| `08-watering.art` | waters your plants, when they need it | a soil sensor, a pump (with a relay) |
| `09-native.art` | every pin on the header, with nothing but libgpiod | nothing |

(with each LED: a resistor, around 330 ohm)

### Reference

#### led

An LED on given pin - or, with a name, one of the board's own (e.g. `'ACT`).

<pre>
<b>led</b> <ins>pin</ins> <i>:integer</i> <i>:literal</i> <i>:block</i>
</pre>

| Option | Type | Description |
|---|---|---|
| `.rgb` | *:logical* | it's three in one, on given pins: `led.rgb [17 22 18]` (red, green & blue) |
| `.lit` | *:logical* | on, from the start |
| `.inverted` | *:logical* | it's on when the pin is low (with `.rgb`: "common anode") |
| `.chip` | *:string* | it's on that chip, e.g. `"/dev/gpiochip1"` (default: the one with the header's pins) |

| And then | |
|---|---|
| `light\on`, `light\off` | turn it on - or off |
| `light\toggle` | turn it off if it's on, or on if it's off |
| `light\on?` | is it on? |
| `light\blink 500` | so long on, so long off, again and again (in milliseconds - or e.g. `` 2`s ``)<br>`.times: 3` - & stop after that many times |
| `light\dim 30` | turn it on, but not all the way: from 0 (off) to 100 (on) - [with PWM](#dimming-things) |
| `` light\pulse 3`s `` | slowly on & slowly off, again and again: each time, for so long - with PWM<br>`.times: 3` - & stop after that many times |
| `lamp\color #orange` | turn it on, in given color (with `.rgb` - & with PWM on all three pins, for anything but the simplest colors) |
| `light\close` | let go of it |

(the board's own lights can't be dimmed)

#### buzzer

A buzzer on given pin: an *active* one - that is, one that beeps on its own, as soon as it's on.

<pre>
<b>buzzer</b> <ins>pin</ins> <i>:integer</i>
</pre>

Same as an `led` (without `.lit`) - plus:

| | |
|---|---|
| `alarm\beep 200` | beep once, for so long<br>`.times: 3` - or that many times |

#### motor

A motor, behind a driver with a pin for each way.

<pre>
<b>motor</b> <ins>ahead</ins> <i>:integer</i>
      <ins>back</ins> <i>:integer</i>
</pre>

| And then | |
|---|---|
| `wheel\forward`, `wheel\backward` | go, as fast as it can |
| `wheel\go 40` | go at given speed: from 100 (forward) to -100 (backward) - with PWM on both pins |
| `wheel\halt` | stop |
| `wheel\close` | stop & let go of its pins |

#### servo

A servo on given pin - with PWM.

<pre>
<b>servo</b> <ins>pin</ins> <i>:integer</i>
</pre>

| Option | Type | Description |
|---|---|---|
| `.narrow` | *:integer*, *:floating* | what it takes for 0 degrees, in milliseconds (default: 1 - if it doesn't get there, try 0.5) |
| `.wide` | *:integer*, *:floating* | ...& for 180 (default: 2 - or try 2.5) |

| And then | |
|---|---|
| `arm\turn 45` | turn it to given angle: from 0 to 180 degrees |
| `arm\relax` | let it loose: it won't try to stay where it is anymore |
| `arm\close` | let go of it |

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
| `on knob\pressed [...]` | whenever it's pressed |
| `on knob\released [...]` | whenever it's released |
| `` on knob\held 2`s [...] `` | whenever it's been pressed for that long (in milliseconds - or e.g. `` 2`s ``) |
| `knob\close` | let go of it |

#### dial

A knob that turns, for as long as you like - on given pins (usually called CLK & DT).

<pre>
<b>dial</b> <ins>one</ins> <i>:integer</i>
     <ins>other</ins> <i>:integer</i>
</pre>

| Option | Type | Description |
|---|---|---|
| `.chip` | *:string* | it's on that chip (default: the one with the header's pins) |

| And then | |
|---|---|
| `on knob\clockwise [...]`, `on knob\counterclockwise [...]` | at every step (it's the other way round? Swap its pins!) |
| `knob\close` | let go of it |

#### sonar

Something that measures how far things are, with sound - on given pins.

<pre>
<b>sonar</b> <ins>trigger</ins> <i>:integer</i>
      <ins>echo</ins> <i>:integer</i>
</pre>

| Option | Type | Description |
|---|---|---|
| `.chip` | *:string* | it's on that chip (default: the one with the header's pins) |

| And then | |
|---|---|
| `eyes\distance` | how far is whatever's in front of it? A *:quantity*, in cm - or `null`, if there's nothing up to 4 meters away |
| `eyes\close` | let go of its pins |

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
| `on door\rises [...]`, `on door\falls [...]` | whenever it goes from low to high - or from high to low |
| `relay\high`, `relay\low`, `relay\toggle` | set it (with `.output`) |
| `door\close` | let go of it |

#### watch

Keep an eye on every pin, & emit their [events](#events) - until there's a `stop`, or nothing left that could happen.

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
sudo arturo tests/install.art
sudo sh tests/pretend.sh

sudo arturo tests/check.art         # every word
sudo arturo tests/examples.art      # every example, with somebody pressing the buttons
```

And on a real Raspberry Pi, there's also what only Linux's PWM can do - measured, on the pins themselves:

```sh
sudo arturo tests/pi.art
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
