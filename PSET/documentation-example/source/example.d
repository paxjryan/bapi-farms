/**
 * Example module used to practice generating documentation with DDoc.
 *
 * This file contains: a documented struct, enum, free function and class with methods
 */
module example;

import std.math;

/**
 * Colors used in the UI.
 */
enum Color
{
    /// Red color
    red,

    /// Green color
    green,

    /// Blue color
    blue
}

/**
 * A simple 2D point struct.
 *
 * Params:
 *     x = horizontal coordinate
 *     y = vertical coordinate
 */
struct Point
{
    /// The X coordinate.
    double x;

    /// The Y coordinate.
    double y;

    /**
     * Computes the distance between this point and another.
     *
     * Params:
     *     other = the point to measure distance to
     *
     * Returns:
     *     the Euclidean distance
     */
    double distanceTo(const Point other) const
    {
        auto dx = x - other.x;
        auto dy = y - other.y;
        return (dx*dx + dy*dy).sqrt;
    }
}

/**
 * Adds two integers.
 *
 * Params:
 *     a = the first integer
 *     b = the second integer
 *
 * Returns:
 *     the sum of `a` and `b`
 */
int add(int a, int b)
{
    return a + b;
}

/**
 * A simple example class.
 */
class Greeter
{
    /// The name of the person being greeted.
    string name;

    /// Constructor: sets the name.
    this(string name)
    {
        this.name = name;
    }

    /**
     * Returns a friendly greeting.
     */
    string greet() const
    {
        return "Hello, " ~ name ~ "!";
    }
}
