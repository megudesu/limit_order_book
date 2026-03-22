----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 04.03.2026 12:21:42
-- Design Name: 
-- Module Name: order_book - Behavioral
-- Project Name: 
-- Target Devices: 
-- Tool Versions: 
-- Description: 
-- 
-- Dependencies: 
-- 
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
-- 
----------------------------------------------------------------------------------


library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity order_book is
  Port (clk : in STD_LOGIC;
        rst : in STD_LOGIC;
        in_valid : in STD_LOGIC;
        in_event : in STD_LOGIC_VECTOR (31 downto 0);
        best_bid : out STD_LOGIC_VECTOR (11 downto 0);
        best_ask : out STD_LOGIC_VECTOR (11 downto 0);
        out_valid : out STD_LOGIC);
end order_book;

architecture Behavioral of order_book is

    type volume_array is array (0 to 4095) of unsigned(15 downto 0);

    signal bid_volume : volume_array := (others => (others => '0'));
    signal ask_volume : volume_array := (others => (others => '0'));

    signal curr_best_bid : unsigned(11 downto 0) := (others => '0');
    signal curr_best_ask : unsigned(11 downto 0) := (others => '1'); -- max

    signal price       : unsigned(11 downto 0);
    signal quantity    : unsigned(15 downto 0);
    signal event_type  : std_logic_vector(3 downto 0);

    signal n : integer;

    -- recompute signals
    signal i : integer;

begin

    event_type <= in_event(31 downto 28);
    price      <= unsigned(in_event(27 downto 16));
    quantity   <= unsigned(in_event(15 downto 0));
    n          <= to_integer(price);

    out_valid <= in_valid;

    process(clk)
        variable best_bid_found : boolean;
        variable best_ask_found : boolean;
    begin
        if rising_edge(clk) then

            if rst = '1' then
                bid_volume <= (others => (others => '0'));
                ask_volume <= (others => (others => '0'));
                curr_best_bid <= (others => '0');
                curr_best_ask <= (others => '1');

            elsif in_valid = '1' then

                case event_type is

                    --------------------------------------------------
                    -- NEW BUY (with matching)
                    --------------------------------------------------
                    when "0000" =>
                        if curr_best_ask /= 0 and price >= curr_best_ask then
                            -- match with ask side
                            if ask_volume(to_integer(curr_best_ask)) > quantity then
                                ask_volume(to_integer(curr_best_ask)) <= 
                                    ask_volume(to_integer(curr_best_ask)) - quantity;
                            else
                                ask_volume(to_integer(curr_best_ask)) <= (others => '0');
                            end if;
                        else
                            bid_volume(n) <= bid_volume(n) + quantity;
                        end if;

                    --------------------------------------------------
                    -- NEW SELL (with matching)
                    --------------------------------------------------
                    when "0001" =>
                        if price <= curr_best_bid then
                            if bid_volume(to_integer(curr_best_bid)) > quantity then
                                bid_volume(to_integer(curr_best_bid)) <= 
                                    bid_volume(to_integer(curr_best_bid)) - quantity;
                            else
                                bid_volume(to_integer(curr_best_bid)) <= (others => '0');
                            end if;
                        else
                            ask_volume(n) <= ask_volume(n) + quantity;
                        end if;

                    --------------------------------------------------
                    -- CANCEL BUY
                    --------------------------------------------------
                    when "0011" =>
                        if bid_volume(n) > quantity then
                            bid_volume(n) <= bid_volume(n) - quantity;
                        else
                            bid_volume(n) <= (others => '0');
                        end if;

                    --------------------------------------------------
                    -- CANCEL SELL
                    --------------------------------------------------
                    when "0100" =>
                        if ask_volume(n) > quantity then
                            ask_volume(n) <= ask_volume(n) - quantity;
                        else
                            ask_volume(n) <= (others => '0');
                        end if;

                    when others =>
                        null;
                end case;

                --------------------------------------------------
                -- RECOMPUTE BEST BID (scan downward)
                --------------------------------------------------
                best_bid_found := false;
                for i in 4095 downto 0 loop
                    if bid_volume(i) > 0 then
                        curr_best_bid <= to_unsigned(i, 12);
                        best_bid_found := true;
                        exit;
                    end if;
                end loop;

                if not best_bid_found then
                    curr_best_bid <= (others => '0');
                end if;

                --------------------------------------------------
                -- RECOMPUTE BEST ASK (scan upward)
                --------------------------------------------------
                best_ask_found := false;
                for i in 0 to 4095 loop
                    if ask_volume(i) > 0 then
                        curr_best_ask <= to_unsigned(i, 12);
                        best_ask_found := true;
                        exit;
                    end if;
                end loop;

                if not best_ask_found then
                    curr_best_ask <= (others => '1');
                end if;

                --------------------------------------------------
                -- OUTPUT
                --------------------------------------------------
                best_bid <= std_logic_vector(curr_best_bid);
                best_ask <= std_logic_vector(curr_best_ask);

            end if;
        end if;
    end process;

end Behavioral;