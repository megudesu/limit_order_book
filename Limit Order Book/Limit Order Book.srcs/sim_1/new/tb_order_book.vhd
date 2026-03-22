library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_order_book is
end tb_order_book;

architecture Behavioral of tb_order_book is

    --------------------------------------------------
    -- DUT COMPONENT
    --------------------------------------------------
    component order_book
        Port (
            clk       : in  STD_LOGIC;
            rst       : in  STD_LOGIC;
            in_valid  : in  STD_LOGIC;
            in_event  : in  STD_LOGIC_VECTOR (31 downto 0);
            best_bid  : out STD_LOGIC_VECTOR (11 downto 0);
            best_ask  : out STD_LOGIC_VECTOR (11 downto 0);
            out_valid : out STD_LOGIC
        );
    end component;

    --------------------------------------------------
    -- SIGNALS
    --------------------------------------------------
    signal clk       : STD_LOGIC := '0';
    signal rst       : STD_LOGIC := '1';
    signal in_valid  : STD_LOGIC := '0';
    signal in_event  : STD_LOGIC_VECTOR (31 downto 0) := (others => '0');
    signal best_bid  : STD_LOGIC_VECTOR (11 downto 0);
    signal best_ask  : STD_LOGIC_VECTOR (11 downto 0);
    signal out_valid : STD_LOGIC;

    constant clk_period : time := 10 ns;

    --------------------------------------------------
    -- FUNCTION: CREATE EVENT
    --------------------------------------------------
    function make_event(
        etype : std_logic_vector(3 downto 0);
        price : integer;
        qty   : integer
    ) return std_logic_vector is
        variable temp : std_logic_vector(31 downto 0);
    begin
        temp(31 downto 28) := etype;
        temp(27 downto 16) := std_logic_vector(to_unsigned(price, 12));
        temp(15 downto 0)  := std_logic_vector(to_unsigned(qty, 16));
        return temp;
    end function;

    --------------------------------------------------
    -- PROCEDURE: SEND EVENT (FIXED)
    --------------------------------------------------
    procedure send_event(
        signal in_event_s : out std_logic_vector(31 downto 0);
        signal in_valid_s : out std_logic;
        constant etype    : std_logic_vector(3 downto 0);
        constant price    : integer;
        constant qty      : integer
    ) is
    begin
        in_event_s <= make_event(etype, price, qty);
        in_valid_s <= '1';
        wait for clk_period;

        in_valid_s <= '0';
        wait for clk_period;
    end procedure;

begin

    --------------------------------------------------
    -- DUT INSTANTIATION
    --------------------------------------------------
    uut: order_book
        port map (
            clk       => clk,
            rst       => rst,
            in_valid  => in_valid,
            in_event  => in_event,
            best_bid  => best_bid,
            best_ask  => best_ask,
            out_valid => out_valid
        );

    --------------------------------------------------
    -- CLOCK GENERATION
    --------------------------------------------------
    clk_process : process
    begin
        while true loop
            clk <= '0';
            wait for clk_period/2;
            clk <= '1';
            wait for clk_period/2;
        end loop;
    end process;

    --------------------------------------------------
    -- STIMULUS
    --------------------------------------------------
    stim_proc: process
    begin
        --------------------------------------------------
        -- RESET
        --------------------------------------------------
        wait for 20 ns;
        rst <= '0';
        wait for clk_period;

        --------------------------------------------------
        -- BASIC FUNCTIONAL TESTS
        --------------------------------------------------

        send_event(in_event, in_valid, "0000", 100, 10); -- buy
        send_event(in_event, in_valid, "0000", 105, 5);  -- better bid
        send_event(in_event, in_valid, "0001", 110, 8);  -- ask
        send_event(in_event, in_valid, "0001", 108, 6);  -- better ask

        --------------------------------------------------
        -- CANCEL TESTS
        --------------------------------------------------

        send_event(in_event, in_valid, "0011", 105, 5); -- cancel buy
        send_event(in_event, in_valid, "0100", 108, 6); -- cancel sell

        --------------------------------------------------
        -- MATCHING TEST
        --------------------------------------------------

        send_event(in_event, in_valid, "0000", 120, 10); -- should match ask

        --------------------------------------------------
        -- STRESS TEST (MULTIPLE EVENTS)
        --------------------------------------------------

        for i in 1 to 100 loop
            send_event(in_event, in_valid, "0000", 90 + (i mod 20), i);
            send_event(in_event, in_valid, "0001", 100 + (i mod 20), i);
        end loop;

        --------------------------------------------------
        -- END SIMULATION
        --------------------------------------------------
        wait;

    end process;

end Behavioral;