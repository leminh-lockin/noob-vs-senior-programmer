return {
    {
        id = "checksum", name = "Neon Checksum", level = "STARTER",
        statement = "A corridor sends N signed integers. Add only the even values and print their sum. Zero and negative even values count.",
        input = "The first line contains N (1 <= N <= 1000). The second line contains N integers between -1000 and 1000.",
        output = "Print one integer. If there are no even values, print 0.",
        exampleIn = "5\n4 -3 6 5 8", exampleOut = "18",
        starter = "n = int(input())\na = list(map(int, input().split()))\n# Print the sum of the even numbers.\n",
    },
    {
        id = "stack", name = "Stack Yard Scan", level = "STARTER",
        statement = "A scanner reads N crate heights in order. Count how many times a crate is strictly taller than the crate immediately before it.",
        input = "The first line contains N (1 <= N <= 1000). The second line contains N heights between 0 and 1000.",
        output = "Print the number of adjacent rises.",
        exampleIn = "5\n2 7 1 6 3", exampleOut = "2",
        starter = "n = int(input())\na = list(map(int, input().split()))\n# Count adjacent rises.\n",
    },
    {
        id = "signal", name = "Signal Burst", level = "INTERMEDIATE",
        statement = "Find the maximum sum of any K consecutive readings in a row of N signed readings.",
        input = "The first line contains N and K (1 <= K <= N <= 1000). The second line contains N integers between -1000 and 1000.",
        output = "Print the largest window sum, including when every sum is negative.",
        exampleIn = "5 2\n1 8 3 6 1", exampleOut = "11",
        starter = "n, k = map(int, input().split())\na = list(map(int, input().split()))\n# Print the maximum sum of a window of length k.\n",
    },
}
