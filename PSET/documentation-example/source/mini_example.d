/**
 * A very small example module for practicing DDoc.
 */
module mini_example;

/// Squares a number.
int square(int x)
{
    return x * x;
}

/**
 * Greets a person by name.
 *
 * Params:
 *     name = the name to greet
 *
 * Returns:
 *     a greeting string
 */
string greet(string name)
{
    return "Hello, " ~ name ~ "!";
}