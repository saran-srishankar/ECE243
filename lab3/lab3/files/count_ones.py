from typing import List


def count_ones(num: int) -> int:
    """num is a 32-bit number. Return the number of 1's in its binary representation"""
    total_ones = 0
    for i in range(32):
        bitmask = 1 << i
        total_ones += ((bitmask & num) >> i)

    return total_ones

def count_ones_array(num_array: List[int]) -> None:
    """Pass in an array of 32-bit words in num_array. Will print the number of one's in each word."""
    print(f"length of array is: {len(num_array)}")
    for num in num_array:
        print(f"{num:#x}\t{count_ones(num)}")


if __name__ == '__main__':
    # print("# of 1's in 0x4a01fead:", count_ones(0x4a01fead))
    # print("# of 1's in 0xf677d671:", count_ones(0xf677d671))
    # print("# of 1's in 0xdc9758d5:", count_ones(0xdc9758d5))
    num_array = [0x4a01fead, 0xf677d671, 0xDC9758D5,0xEBBD45D2,0x8059519D, 0x76D8F0D2, 0xB98C9BB5, 0xD7EC3A9E, 0xD9BADC01, 0x89B377CD]

    count_ones_array(num_array)