import unittest

from app import eta_minutes


class EtaTest(unittest.TestCase):
    def test_one_item_next_door(self):
        self.assertEqual(eta_minutes(0, 1), 6)

    def test_distance_adds_road_time(self):
        self.assertEqual(eta_minutes(3, 10), 22)

    def test_bad_input(self):
        with self.assertRaises(ValueError):
            eta_minutes(-1, 1)
        with self.assertRaises(ValueError):
            eta_minutes(1, 0)


if __name__ == "__main__":
    unittest.main()
